"""Rebuild the OFL world sign subsets. See assets/type/boards/README.md."""
import json
import re
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
SOURCES = {
    'stage': 'MaShanZheng-Regular.ttf',
    'hand': 'LongCang-Regular.ttf',
    'shop': 'ZCOOLXiaoWei-Regular.ttf',
    'ink': 'Iansui-Regular.ttf',
    'stone': 'NotoSerifCJK-Bold.ttc',
}


def build(source, key, text):
    font = TTFont(source, fontNumber=2 if key == 'stone' else 0, recalcTimestamp=False)
    chars = set(text.replace('\n', ''))
    missing = chars.difference(map(chr, font.getBestCmap()))
    if missing:
        raise ValueError(f'{key} lacks {missing}')
    subsetter = subset.Subsetter()
    subsetter.populate(text=''.join(sorted(chars)))
    subsetter.subset(font)
    family = 'GuiDeng Board ' + key.title()
    name = family.replace(' ', '')
    names = {1: family, 2: 'Regular', 3: name, 4: family, 6: name, 16: family, 17: 'Regular'}
    for record in font['name'].names:
        if record.nameID in names:
            record.string = names[record.nameID].encode(record.getEncoding())
    if 'CFF ' in font:
        cff = font['CFF '].cff
        cff.fontNames[0] = name
        cff.topDictIndex[0].FullName = family
        cff.topDictIndex[0].FamilyName = family
    ext = '.otf' if 'CFF ' in font else '.ttf'
    font.save(ROOT / 'assets/type/boards' / (key + ext))


if __name__ == '__main__':
    spec = (ROOT / 'scripts/world/inscriptions.gd').read_text(encoding='utf-8')
    for key, filename in SOURCES.items():
        titles = re.findall(r'("[^"]+"):\["' + key + '"', spec)
        if not titles:
            raise ValueError(key)
        build(Path(sys.argv[1]) / filename, key, ''.join(map(json.loads, titles)))
