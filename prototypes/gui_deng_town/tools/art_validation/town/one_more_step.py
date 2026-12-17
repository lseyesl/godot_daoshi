"""《多一步》声画合成。在项目根目录运行，输入为同名 Godot 脚本的渲染目录。"""
import argparse
import json
import subprocess
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

FPS = 16
SHOTS = (4, 5, 3, 4, 4, 4, 3, 3, 3, 4)
DURATION = sum(SHOTS) + 3
RATE = 48000
SIZE = (1280, 720)


@lru_cache(None)
def clip(name):
    path = Path('assets', name + '.wav' if '/' in name else f'foley/{name}.ogg')
    raw = subprocess.check_output(['ffmpeg', '-v', 'error', '-i', str(path),
                                   '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'])
    sample = np.frombuffer(raw, '<f4')
    return sample / max(0.001, abs(sample).max())


def soundtrack(folder, duration=DURATION, score=None):
    t = np.arange(RATE * duration) / RATE
    mix = np.zeros((len(t), 2))
    rng = np.random.default_rng(17)

    def play(name, start, gain, pan=0., speed=1., cutoff=15500, echo=.17, reverse=False, trim=0.):
        x = clip(name)[round(trim * RATE):]
        if reverse:
            x = x[::-1]
        if speed != 1:
            x = np.interp(np.arange(0, len(x), speed), np.arange(len(x)), x)
        x = sosfilt(butter(2, cutoff, fs=RATE, output='sos'), x)
        x[:96] *= np.linspace(0, 1, 96)
        x[-600:] *= np.linspace(1, 0, 600)
        for delay, amount, direction in [(0, 1, pan), (.086, echo, -pan),
                                          (.174, echo * .48, -pan * .6), (.281, echo * .23, pan)]:
            i = round((start + delay) * RATE)
            left, right = max(0, i), min(len(t), i + len(x))
            if right <= left:
                continue
            mix[left:right] += (x[left-i:right-i, None] * gain * amount *
                                np.sqrt([1 - direction, 1 + direction]))

    (score or original_score)(folder, t, mix, play, rng)
    mix = np.tanh(mix * 1.42)
    wavfile.write(folder / 'mix.wav', RATE, (mix * (28000 / abs(mix).max())).astype('<i2'))


def original_score(folder, t, mix, play, rng):
    for start in (0, 21.5):
        play('river', start, .086, -.52, .91, 3700)
        play('leaves', start - 2.1, .055, .62, .88, 6200)
        play('insects', start, .033, .35, .89)
    for start in (-4, 13, 30):
        play('ambience/bamboo-wind', start, .086, -.22, .83)
    # 暮鼓的低频余响在空桥处退去，后半段让位于近处的脚步。
    mix *= np.interp(t, [0, 1, 9, 10.3, 12, 15.5, 20, 21.3, 26, 27, 32, 33, 35, 37],
                     [0, 1, .84, .15, .3, 1, .8, .36, .47, .12, .15, .88, .73, 0])[:, None]
    pedal = (np.sin(t * 2 * np.pi * 65.41) + .54 * np.sin(t * 2 * np.pi * 66.05)
             + .39 * np.sin(t * 2 * np.pi * 130.82))
    pad = np.interp(t, [0, 4, 9, 11, 16, 20, 24, 26.95, 27, 32.8, 33],
                    [0, .013, .021, 0, .018, .04, .027, .06, 0, .052, 0])
    mix += (pedal * pad)[:, None]
    play('time/evening-drum', .47, .36, -.18, .87, 3200, .34)
    play('lantern', 2.1, .12, .41, .9)
    contacts = json.loads((folder / 'steps.json').read_text())
    for j, (tick, side) in enumerate(contacts):
        at = tick / 60 + (4 if tick < 480 else 8)
        pan = -.14 if side == 'left' else .14
        play(f'stone-step-{j % 4 + 1}', at, .3 if at < 10 else .255, pan, rng.uniform(.96, 1.03))
        play('gear', at - .085, .068, -pan, rng.uniform(.89, 1.08))
        if 17 < at < 20:
            play('stone-step-2', at + .32, .115, -.62, .78, 2400, .35)
    play('gear', 10.04, .09, .15, .86)
    for at, gain, pan in [(10.67, .4, -.55), (21.94, .34, -.64),
                          (26.8, .48, .32), (38.84, .38, 0)]:
        play('stone-step-2', at, gain, pan, .76, 4600, .24)
        play('stone-land', at + .018, gain * .48, pan, .77, 710)
    play('creak', 13.24, .13, .48, .68, 2700, .3)
    play('spirit-in', 19.5, .12, -.36, .58, 2500)
    play('innkeeper', 22.5, .16, -.38, .81)
    play('spirit-out', 25, .16, -.43, .8)
    play('time/evening-drum', 27, .39, 0, .73, 2100)
    play('innkeeper', 30.31, .19, .11, .67)
    play('time/morning-bell', 33, .135, .08, .95, 4300, .21)
    mix *= np.interp(t, [0, 36, 38.75, 39.5, 40], [1, 1, .55, .45, 0])[:, None]


@lru_cache(None)
def vignette(w, h):
    y, x = np.ogrid[-1:1:complex(h), -1:1:complex(w)]
    return (1 - .082 * (x*x + y*y)**1.65).astype('f')[:, :, None]


def grade(path):
    # 保留橙色灯芯，弱化远景粉雾。居中裁为 16:9。
    with Image.open(path) as src:
        w, h = src.size
        top = (h - round(w * 9 / 16)) // 2
        rgb = np.array(src.convert('RGB').crop((0, top, w, h-top)), dtype='f')
    r, g, b = rgb.transpose(2, 0, 1)
    luma = .26*r + .65*g + .09*b
    fire = np.clip((r - g - 22) / 90, 0, 1) * np.clip((r - 115) / 90, 0, 1)
    mid = np.clip(luma / 68, 0, 1) * np.clip((194-luma)/84, 0, 1)
    gain = mid * (1 - fire)
    rgb = .85*rgb + .15*luma[:, :, None]
    rgb[:, :, 0] -= gain * 29
    rgb[:, :, 1] += gain * 4
    rgb[:, :, 2] += gain * 12
    rgb = (rgb - 24) * 1.09 + 21 + 5.0 * np.exp(-((luma[:, :, None] - 43) / 24)**2)
    rgb *= vignette(w, h - top*2)
    rgb += np.array([0, 3, 6], dtype='f')
    image = Image.fromarray(rgb.clip(0, 255).astype('uint8'))
    return image.resize(SIZE, Image.Resampling.LANCZOS)


def title_card(font_path):
    canvas = Image.new('RGB', SIZE, (10, 16, 19))
    draw = ImageDraw.Draw(canvas)
    def font(size):
        return ImageFont.truetype(font_path, size, index=2 if font_path.endswith('ttc') else 0)
    for i, char in enumerate('多一步'):
        draw.text((480+i*144, 349), char, (226, 216, 188), font(104), anchor='mm')
    draw.rounded_rectangle((871, 308, 906, 390), 4, fill=(132, 48, 33))
    for i, char in enumerate('歸燈'):
        draw.text((889, 328+i*35), char, (235, 206, 166), font(29), anchor='mm')
    return canvas


def edit(folder, out, font, shots=SHOTS, end_seconds=3, filename="one-more-step.mp4"):
    black = Image.new('RGB', SIZE)
    title = title_card(font)
    cmd = ['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24',
           '-s', '1280x720', '-r', str(FPS), '-i', '-', '-i', str(folder / 'mix.wav'),
           '-vf', 'scale=out_color_matrix=bt709,format=yuv420p', '-colorspace', 'bt709',
           '-color_primaries', 'bt709', '-color_trc', 'bt709', '-c:v', 'libx264',
           '-threads', '3', '-crf', '15', '-preset', 'fast', '-c:a', 'aac', '-b:a',
           '192k', '-movflags', '+faststart', str(out / filename)]
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as encoder:
        for shot, duration in enumerate(shots):
            # 门楼回环，刻意逐帧重用开场。
            source = shot if shot != 9 else 0
            for i in range(round(duration * FPS)):
                frame = grade(folder / f'{source:02}-{i:03}.png')
                if shot == 0 and i < FPS:
                    frame = Image.blend(black, frame, i / FPS)
                if shot == len(shots)-1 and i >= FPS * (duration - 1):
                    frame = Image.blend(black, frame, (duration * FPS-1-i) / FPS)
                encoder.stdin.write(frame.tobytes())
        for i in range(FPS * end_seconds):
            alpha = max(0., min(1., (i-3)/6, (FPS*end_seconds-i-1)/7))
            encoder.stdin.write(Image.blend(black, title, alpha).tobytes())
        encoder.stdin.close()
        if encoder.wait():
            raise RuntimeError('FFmpeg 编码失败')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('frames', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--font', default='/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc')
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    soundtrack(args.frames)
    edit(args.frames, args.output, args.font)
