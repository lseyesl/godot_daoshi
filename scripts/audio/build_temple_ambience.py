"""Synthesize original loopable wind and running water for the hillside."""
from array import array
import math
from pathlib import Path
import random
import sys
import wave

RATE = 22050
SECONDS = 16
FADE = RATE
OUTPUT = Path(sys.argv[1])
OUTPUT.mkdir(parents=True, exist_ok=True)


def make_loop(name, seed):
    rng = random.Random(seed)
    slow = 0.0
    middle = 0.0
    fast = 0.0
    seconds = SECONDS * RATE
    samples = []
    for frame in range(seconds + FADE):
        t = frame / RATE
        raw = rng.uniform(-1.0, 1.0)
        slow += (raw - slow) * .018
        middle += (raw - middle) * .090
        fast += (raw - fast) * .34
        if name == "bamboo-wind":
            swell = .48 + .36 * math.sin(t * .61 + .4) ** 2 + .16 * math.sin(t * 1.28) ** 2
            value = swell * (slow * .76 + (middle - slow) * .40 + (fast - middle) * .10)
        else:
            ripple = .86 + .09 * math.sin(t * 2.34) + .04 * math.sin(t * 7.3 + .4)
            value = ripple * ((fast - middle) * .55 + (middle - slow) * .69 + slow * .21)
        samples.append(value)
    peak = max(abs(value) for value in samples)
    gain = .54 * 32767 / peak
    for frame in range(FADE):
        t = frame / FADE
        weight = t * t * (3.0 - 2.0 * t)
        samples[frame] = samples[seconds + frame] * (1.0 - weight) + samples[frame] * weight
    pcm = array("h", (round(samples[i] * gain) for i in range(seconds)))
    if sys.byteorder != "little":
        pcm.byteswap()
    with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as output:
        output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(pcm.tobytes())


make_loop("bamboo-wind", 52731)
make_loop("creek-current", 52747)
