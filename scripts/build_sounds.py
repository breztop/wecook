"""Rebuild wecook's original mono PCM effects with Python 3."""
import math
from pathlib import Path
import random
import struct
import wave
import subprocess
from tempfile import TemporaryDirectory

from authoring_paths import stage_root, destination
OUT = stage_root() / "audio"
RATE = 44100
rng = random.Random(2026)


def write(name, duration, sample, output=None):
    with wave.open(str(output if output is not None else destination(OUT / (name + ".wav"))), "wb") as wav:
        wav.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        frames = bytearray()
        for i in range(int(RATE * duration)):
            t = i / RATE
            fade = min(1, t * 250, (duration - t) * 70)
            frames.extend(struct.pack("<h", int(20500 * fade * math.tanh(sample(t)))))
        wav.writeframes(frames)


def ping(name, pitches, length=.2):
    def sample(t):
        total = 0
        for i, note in enumerate(pitches):
            x = t - length * .43 * i
            if x >= 0:
                phase = math.tau * note * x
                total += (math.sin(phase) + .29 * math.sin(2.01 * phase) + .11 * math.sin(3 * phase) + .15 * math.sin(5.32 * phase) * math.exp(-80*x)) * min(1, x * 300) * math.exp(-4 * x / length)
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
        click = math.exp(-135*t) * (.32 * math.sin(11300*t) + .2 * rng.uniform(-1, 1))
        return env * (sound * .8 + click)
    write(name, duration, sample)


def ambience(name):
    low = mid = 0
    def sample(t):
        nonlocal low, mid
        noise = rng.uniform(-1, 1)
        low += .027 * (noise - low)
        mid += .194 * (noise - mid)
        if name == "wind":
            return (low + .07 * mid) * (1.0 + .55 * math.sin(math.pi * t / 2) + .32 * math.sin(math.pi * t * 1.25))
        if name == "harbor":
            return (low + mid * .12) * (1.2 + math.sin(t * 1.57))
        crowd = low * (1 + .35 * math.sin(t * 3.7))
        # Distant crockery and a short rattle behind the stalls.
        for start, freq in [(1.3, 934), (1.38, 847), (4.72, 1253)]:
            if t >= start:
                crowd += .22 * math.sin(math.tau * freq * (t - start)) * math.exp(-18 * (t - start))
        return crowd
    with TemporaryDirectory() as temp:
        pcm = Path(temp) / (name + ".wav")
        write(name, 8, sample, pcm)
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i",
                        str(pcm), "-c:a", "libvorbis", "-q:a", "6",
                        str(destination(OUT / (name + ".ogg")))], check=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for key, notes in {
        "pickup": [482, 720], "catch": [695, 1040], "clean": [810, 1215],
        "ready": [660, 988, 1320], "alarm": [834, 834], "ticket": [1174, 880],
        "serve": [523, 659, 784], "combo": [784, 988, 1174, 1568],
        "expired": [440, 330, 220], "win": [523, 659, 784, 1046, 1318],
        "merge": [790, 1185, 1580], "respawn": [660, 990, 1320], "dock": [186, 372],
        "unlock": [590, 884, 1180, 1480], "button": [840, 1260], "pause": [720, 480], "tick": [960]
    }.items():
        ping(key, notes, .105 if key in ("button", "tick") else .175)
    for params in [
        ("fall", .55, .3, 390, 2), ("step", .11, .1, 105, 5), ("hit", .22, .21, 84, 4),
        ("place", .12, .22, 230, 5), ("chop", .125, .75, 365, 7),
        ("sizzle", .53, .96, 0, 0), ("wash", .47, .26, 0, 0),
        ("burn", .64, .16, 68, 3), ("throw", .21, .15, 320, 0),
        ("dash", .17, .064, 0, 0)
    ]:
        texture(*params)
    def laugh(t):
        x = t % .185
        phase = math.tau * (415 + int(t / .185) * 36 - 540*x) * x
        return math.sin(math.pi*x/.185)**2 * (.6*math.sin(phase)+.3*math.sin(2*phase)+.24*math.sin(3*phase))
    write("laugh", .555, laugh)
    def boil(t):
        x = t % .087
        return math.exp(-69*x) * math.sin(math.tau * (250 + 6800*x + 56*int(t/.087)) * x)
    write("boil", .41, boil)
    for zone in ("harbor", "market", "wind"):
        ambience(zone)
