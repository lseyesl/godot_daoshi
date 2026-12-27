"""Check Git identities and staged blobs, never substituting working-tree files."""
import argparse
import io
import os
from pathlib import Path
import re
import subprocess
import sys
import zipfile

PUBLIC = b"lseyesl" + b"@163.com"
LICENSE = "prototypes/gui_deng_town/assets/type/NOTO-LICENSE.txt"
MAIL = re.compile(rb"[\w.+%-]{1,64}@[\w.-]+\.(?:com|net|org|edu|gov|[a-z]{2,12})\b", re.I)
LOCAL = re.compile(rb"(?i)(?<![\w])(?:/(?:home|users|workspace|root|mnt|volumes|private|tmp)/|[a-z]:[\\/]+[\w.-]{2,}[\\/])")
SECRET = re.compile(rb"-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----|(?:gh[pousr]_|github_pat_|hf_|sk-)[\w-]{20,}|AKIA[A-Z0-9]{16}|AIza[\w-]{35}|https?://[^\s/:]+:[^\s/@]+@")
FIELD = re.compile(rb'''(?im)^\s*(?:export\s+)?["']?(?:password|passwd|secret|api[_-]?key|access_token|auth_token|token)["']?\s*[:=]\s*["']?[\w+/.=-]{8,}["']?\s*[,;]?\s*$''')
PERSONAL = re.compile(rb"(?<![\w.])(?:1[3-9]\d{9}|\d{6}(?:19|20)\d{2}[01]\d[0-3]\d{4}[\dX])(?![\w.])")
LIMIT = 512 << 20


def git(*args):
    return subprocess.check_output(["git", *args])


def inspect(name, data, depth=0):
    if len(data) > LIMIT or depth > 4:
        raise ValueError("oversize or nested archive")
    base = name.lower().replace("\\", "/").split("/")[-1]
    if base in {"id_rsa", "id_ed25519", ".git-credentials", "export_credentials.cfg", ".env"} or (
        base.startswith(".env.") and base not in {".env.example", ".env.sample"}
    ) or base.endswith((".pem", ".p12", ".key", ".jks", ".keystore")):
        yield "credential filename"
    if data.startswith(b"\x28\xb5\x2f\xfd"):
        try:
            import zstandard
        except ImportError:
            data = subprocess.check_output(["zstd", "-qdc"], input=data)
        else:
            with zstandard.ZstdDecompressor().stream_reader(data) as stream:
                data = stream.read(LIMIT + 1)
        if len(data) > LIMIT:
            raise ValueError("oversize blend")
    if data.startswith(b"PK\x03\x04") or name.lower().endswith(".zip"):
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            if sum(x.file_size for x in archive.infolist()) > LIMIT:
                raise ValueError("oversize archive")
            for item in archive.infolist():
                yield from inspect(item.filename, archive.read(item), depth + 1)
            yield from content(archive.comment, False)
    else:
        yield from content(data, name == LICENSE and depth == 0, name.endswith(".py"))
    yield from content(os.fsencode(name), False)


def content(data, license_text, python_source=False):
    binary = b"\0" in data[:8192]
    if binary:
        # Require a directory and filename to distinguish drive paths from pixel data.
        roots = (b"home", b"Users", b"workspace", b"root", b"tmp", b"mnt", b"Volumes", b"private")
        for prefix in [b"/" + root + b"/" for root in roots] + [b":\\", b":/"]:
            start = data.find(prefix)
            while start >= 0:
                if prefix.startswith(b"/") or re.match(
                    rb"[A-Za-z]:([\\/])[A-Za-z][\w .-]{2,}\1",
                    data[max(0, start-1):start+260]
                ):
                    yield "embedded local path"
                    break
                start = data.find(prefix, start + 1)
        if b"PRIVATE KEY-----" in data:
            yield "private key"
        if b"@" in data:
            for domain in re.finditer(rb"@[a-zA-Z0-9.-]+\.(?:com|net|org|cn|io)\b", data):
                if (domain.end() == len(data) or data[domain.end()] in b"\0\n\r\t <>\"',;"
                        ) and MAIL.search(data[max(0, domain.start()-64):domain.end()]):
                    yield "embedded email"
                    break
        return
    if LOCAL.search(data):
        yield "local path"
    if not license_text and b"@" in data:
        for match in MAIL.finditer(data):
            if python_source and match[0].endswith(
                (b".co", b".matrix", b".vertices", b".Translation", b".normal", b".center", b".bones")
            ):
                continue
            if match[0].lower() != PUBLIC:
                yield "email"
                break
    if SECRET.search(data) or FIELD.search(data):
        yield "credential"
    if PERSONAL.search(data):
        yield "personal number"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--all", action="store_true", help="check the complete index")
    group.add_argument("--message", type=Path)
    args = parser.parse_args()
    errors = 0
    for role in ("GIT_AUTHOR_IDENT", "GIT_COMMITTER_IDENT"):
        if not git("var", role).startswith(b"lseyesl <" + PUBLIC + b"> "):
            print("Privacy rejected:", role, file=sys.stderr)
            errors += 1
    if args.message:
        if list(content(args.message.read_bytes(), False)):
            print("Privacy rejected: commit message", file=sys.stderr)
            errors += 1
        return int(bool(errors))
    changed = None if args.all else set(git("diff", "--cached", "--no-relative", "--no-renames",
                                            "--diff-filter=ACMT", "--name-only", "-z").split(b"\0"))
    count = 0
    with subprocess.Popen(["git", "cat-file", "--batch"], stdin=subprocess.PIPE,
                          stdout=subprocess.PIPE) as proc:
        # Match diff paths from the repository root even when invoked below it.
        for row in git("ls-files", "--stage", "--full-name", "-z", "--", ":/").split(b"\0"):
            if not row:
                continue
            meta, path = row.split(b"\t", 1)
            if changed is not None and path not in changed:
                continue
            mode, oid, stage = meta.split()
            count += 1
            proc.stdin.write(oid + b"\n")
            proc.stdin.flush()
            header = proc.stdout.readline().split()
            if stage != b"0" or len(header) != 3 or header[1] != b"blob":
                raise SystemExit("Privacy check cannot read staged object")
            data = proc.stdout.read(int(header[2]))
            if proc.stdout.read(1) != b"\n":
                raise SystemExit("Truncated blob")
            try:
                flags = set(inspect(os.fsdecode(path), data))
            except Exception as exc:
                flags = {"unreadable asset (" + type(exc).__name__ + ")"}
            if flags:
                print("Privacy rejected: index item", count, oid[:10].decode(), sorted(flags), file=sys.stderr)
                errors += 1
        proc.stdin.close()
    print("Privacy checked", count, "files,", errors, "issues")
    return int(bool(errors or proc.returncode))


if __name__ == "__main__":
    sys.exit(main())
