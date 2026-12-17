"""Mix the director cue sheet against the second cut, with source attack compensation."""
import argparse
import json
from pathlib import Path

import numpy as np

from one_more_step import edit, soundtrack

SHOTS = (2, 5, 5, 2.5, 4, 6.5, 2.5, .5, 2)
END = 2


def score(folder, t, mix, play, rng):
    events = json.loads((folder / 'events.json').read_text())
    for start in [0, 20.5]:
        play('river', start, .082, -.53, .94, 3400)
        play('leaves', start-1., .047, .67, .89, 5100)
        play('insects', start, .036, .3, .92)
    for start in [-4, 13]:
        play('ambience/bamboo-wind', start, .09, -.23, .86)
    play('creak', 12.46, .104, .43, .65, 2100)
    play('lantern', .94, .073, .42)
    play('spirit-in', 17.96, .116, -.38, .64, 2800)
    drone = (np.sin(2*np.pi*t*65.41) + .65*np.sin(2*np.pi*t*66.05)
             + .27*np.sin(2*np.pi*t*130.82))
    mix += (drone*np.interp(t, [0, 7, 12, 18, 21, 24, 27.9, 28],
                            [0, .017, .008, .026, .032, .048, .035, 0]))[:, None]
    # Pull the entire bed back before each off-screen step.
    mix *= np.interp(t, [0, .8, 7.65, 8.33, 9.45, 12, 16, 20.8, 21.25, 22.1,
                         23, 24.22, 24.64, 25.38, 26, 27.85, 28, 29.9, 30],
                     [0, 1, .9, .1, .12, .9, .88, .84, .08, .1, .72, .73,
                      .065, .07, .58, .65, .94, .22, 0])[:, None]
    walk = 0
    for k in events:
        at, pan, gain = k['t'], k['pan'], 10**(k['db']/20)
        if k['id'] == '暮鼓':
            play('time/evening-drum', at, gain*.84, -.2, .86, 3100, .32, trim=.059)
        elif k['id'] == '晨钟':
            play('time/morning-bell', at, gain*.74, .08, .95, 3800)
        elif k['id'] == '衣料':
            play('gear', at, gain*.3, .18, .84, trim=.004)
        elif k['id'] == '石板脚步' and k.get('role') != 'extra':
            i = walk % 4
            play(f'stone-step-{i+1}', at, gain*.8, pan, rng.uniform(.97, 1.03),
                 trim=(.068, .103, .097, .079)[i])
            play('gear', at-.084, .06, -pan, rng.uniform(.87, 1.07))
            walk += 1
        elif k.get('role') == 'extra':
            play('stone-step-2', at, gain*.65, pan, .77, 4900, .24, trim=.103)
            play('stone-land', at+.008, gain*.31, pan, .81, 840)
    play('gear', 22.06, .12, -.34, .8)
    play('innkeeper', 25.42, .154, .16, .68)
    play('time/evening-drum', 25.31, .23, 0, .72, 1300)
    mix *= np.interp(t, [0, 29.5, 31, 31.22, 31.43, 32],
                     [1, 1, .17, .56, .53, 0])[:, None]


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('frames', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--font', default='/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc')
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    soundtrack(args.frames, int(sum(SHOTS)) + END, score)
    edit(args.frames, args.output, args.font, SHOTS, END, 'one-more-step-v2.mp4')
