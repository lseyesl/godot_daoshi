"""Generate lossless candidates from the town queues via local ComfyUI."""
import argparse
import json
from pathlib import Path
import time
from urllib.parse import urlencode
from urllib.request import urlopen

BASE = Path(__file__).parent
API = "http://127.0.0.1:8188"
FIRST = {
    "horror_snap": "Single dry twig breaking underfoot, a short sharp woody crack, isolated clean foley in silence.",
    "horror_bare": "One wet bare foot planting on a stone slab, soft fleshy slap and tiny wet squish, isolated close foley.",
    "foley_tap": "One gentle tap of a wooden umbrella handle on an old wooden door, short hollow resonance, isolated dry studio foley.",
    "foley_fourth": "One short muted knuckle knock on a hollow wooden wall, short natural decay, isolated foley.",
    "bed_river": "Continuous gentle broad river current rippling past a stone bank, soft small water laps, steady quiet natural water ambience, seamless loop.",
    "bed_insects": "Quiet continuous night crickets, two or three soft alternating chirps at different pitches in a rural mountain valley, steady insect ambience loop.",
    "score_return": "Cinematic Chinese folk instrumental music, 56 bpm. A continuous bed of soft bamboo flute and warm strings, delicate guqin zither plucking A C E A, sliding back to the low note. An eerie moment of recognition, soft decay.",
    "score_inn": "56 bpm intimate traditional Chinese folk music, a sustained breathy reed organ drone and a continuous flowing instrumental melody. Quiet sanxian lute plucks descending E C A, a faint sustained sheng reed chord approaches. Familiar but subtly unsettling, sparse, soft ending.",
    "score_title": "Traditional Chinese instrumental, 56 BPM, A minor pentatonic. Misty mountain village mystery. Sparse solo guqin zither plucks descending E C A, breathy low xiao bamboo flute answers every two bars, faint sheng drone. Spacious, restrained, haunting, delicate harmonics, seamless ambient loop.",
    "score_ending": "Melancholic traditional Chinese film score, 52 BPM. Continuous warm sustained strings with a flowing legato woodwind melody throughout. Low guqin zither plucks descending E C A then low E A, solo xiao bamboo flute echoes the last two notes. Gentle sheng chords, compassion, acceptance then solitude. Final four seconds ring into silence.",
}


def cues():
    for kind, name in [('sfx', 'queue'), ('music', 'music_queue')]:
        for line in (BASE / (name + '.jsonl')).read_text(encoding='utf8').splitlines():
            row = json.loads(line)
            if row['workflow'] == kind:
                yield row


def graph(row, seed):
    def node(kind, **inputs):
        return dict(class_type=kind, inputs=inputs)
    model = 'stable_audio_3_small_' + row['workflow'] + '.safetensors'
    return {
        '1': node('CheckpointLoaderSimple', ckpt_name=model),
        '2': node('CLIPLoader', clip_name='t5gemma_b_b_ul2.safetensors', type='stable_audio', device='default'),
        '3': node('CLIPTextEncode', clip=['2', 0], text=FIRST.get(row['id'], row['prompt'])),
        '4': node('CLIPTextEncode', clip=['2', 0], text=''),
        '5': node('EmptyLatentAudio', seconds=max(3, row['duration_s'] + (4 if row['loop'] else 0)), batch_size=1),
        '6': node('KSampler', model=['1', 0], positive=['3', 0], negative=['4', 0],
                  latent_image=['5', 0], seed=seed, steps=10, cfg=1, sampler_name='lcm', scheduler='simple', denoise=1),
        '7': node('VAEDecodeAudio', samples=['6', 0], vae=['1', 2]),
        '8': node('SaveAudio', audio=['7', 0], filename_prefix='audio/guideng/' + row['id']),
    }


def generate(row, dest, seed):
    target = dest / (row['id'] + '.flac')
    if target.exists():
        return
    prompt = graph(row, seed)
    print(row['id'], seed, flush=True)
    job = json.load(urlopen(API + '/prompt', json.dumps(dict(prompt=prompt)).encode(), timeout=30))['prompt_id']
    for _ in range(1800):
        time.sleep(2)
        result = json.load(urlopen(API + '/history/' + job, timeout=30)).get(job)
        if result:
            if '8' not in result['outputs']:
                raise RuntimeError(str(result['status'])[:1200])
            audio = result['outputs']['8']['audio'][0]
            data = urlopen(API + '/view?' + urlencode(audio), timeout=120).read()
            if not data.startswith(b'fLaC'):
                raise ValueError('Expected FLAC')
            target.with_suffix('.json').write_text(json.dumps(dict(job=job, prompt=prompt), ensure_ascii=False, indent=2), encoding='utf8')
            target.write_bytes(data)
            return
    raise TimeoutError(job)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('ids', nargs='*')
    parser.add_argument('--offset', type=int, default=0)
    args = parser.parse_args()
    catalog = {r['id']: r for r in cues()}
    rows = [catalog[key] for key in (args.ids or FIRST)]
    args.output.mkdir(parents=True, exist_ok=True)
    for row in rows:
        generate(row, args.output, row.get('seed', 81000 + list(catalog).index(row['id'])) + args.offset)
