"""Rebuild wecook's original mono PCM effects with Python 3."""
import math
from pathlib import Path
import random
import struct
import wave

OUT = Path(__file__).resolve().parents[1] / "wecook/assets/audio"
RATE = 22050
rng = random.Random(2026)


def write(name, duration, sample):
    with wave.open(str(OUT / (name + ".wav")), "wb") as wav:
        wav.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        frames = bytearray()
        for i in range(int(RATE * duration)):
            t = i / RATE
            fade = min(1, t * 250, (duration - t) * 70)
            frames.extend(struct.pack("<h", int(18000 * fade * max(-1, min(sample(t), 1)))))
        wav.writeframes(frames)


def ping(name, pitches, length=.2):
    def sample(t):
        total = 0
        for i, note in enumerate(pitches):
            x = t - length * .43 * i
            if x >= 0:
                phase = math.tau * note * x
                total += (math.sin(phase) + .18 * math.sin(2.02 * phase)) * min(1, x * 300) * math.exp(-4 * x / length)
        return .63 * total
    write(name, length * (1 + .43 * (len(pitches) - 1)), sample)


def texture(name, duration, cutoff, pitch, decay):
    low = 0
    def sample(t):
        nonlocal low
        low += cutoff * (rng.uniform(-1, 1) - low)
        x = t / duration
        env = math.exp(-decay * x) if decay else math.sin(math.pi * x)
        sound = low * .75 / math.sqrt(cutoff)
        if pitch:
            sound += .48 * math.sin(math.tau * pitch * t * (1.4 - .6 * x))
        return env * sound
    write(name, duration, sample)


def ambience(name):
    low = mid = 0
    def sample(t):
        nonlocal low, mid
        noise = rng.uniform(-1, 1)
        low += .027 * (noise - low)
        mid += .194 * (noise - mid)
        if name == "harbor":
            return (low + mid * .12) * (1.2 + math.sin(t * 1.57))
        crowd = low * (1 + .35 * math.sin(t * 3.7))
        # Distant crockery and a short rattle behind the stalls.
        for start, freq in [(1.3, 934), (1.38, 847), (4.72, 1253)]:
            if t >= start:
                crowd += .22 * math.sin(math.tau * freq * (t - start)) * math.exp(-18 * (t - start))
        return crowd
    write(name, 8, sample)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for key, notes in {
        "pickup": [482, 720], "catch": [695, 1040], "clean": [810, 1215],
        "ready": [660, 988, 1320], "alarm": [834, 834], "ticket": [1174, 880],
        "serve": [523, 659, 784], "combo": [784, 988, 1174, 1568],
        "expired": [440, 330, 220], "win": [523, 659, 784, 1046, 1318],
        "button": [608], "pause": [720, 480], "tick": [960]
    }.items():
        ping(key, notes, .105 if key in ("button", "tick") else .235)
    for params in [
        ("step", .11, .1, 105, 5), ("hit", .22, .21, 84, 4),
        ("place", .12, .22, 230, 5), ("chop", .125, .75, 365, 7),
        ("sizzle", .53, .96, 0, 0), ("wash", .47, .26, 0, 0),
        ("burn", .64, .16, 68, 3), ("throw", .21, .15, 320, 0),
        ("dash", .17, .064, 0, 0)
    ]:
        texture(*params)
    for zone in ("harbor", "market"):
        ambience(zone)
