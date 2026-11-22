"""Writes the game's small sound effects as WAV files in assets/sounds.

Run from the project folder: python tool/make_sounds.py
"""
import math
import os
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sounds")


def tone(freqs, seconds, volume=0.35, square=True):
    """A sound that moves through freqs evenly and fades out at the end."""
    n = int(RATE * seconds)
    samples = []
    phase = 0.0
    for i in range(n):
        t = i / n
        f = freqs[min(int(t * len(freqs)), len(freqs) - 1)]
        phase += 2 * math.pi * f / RATE
        s = math.sin(phase)
        if square:
            s = 1.0 if s >= 0 else -1.0
        fade = min(1.0, (1 - t) * 6) * min(1.0, i / 60)
        samples.append(s * volume * fade)
    return samples


def save(name, samples):
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s * 32767)) for s in samples))



save("move.wav", tone([260, 220], 0.05, 0.15, square=False))
save("merge.wav", tone([523, 784], 0.09, 0.25, square=False))
save("won.wav", tone([523, 659, 784, 1047, 1319], 0.8, 0.3))
save("lost.wav", tone([392, 330, 262, 196], 0.8, 0.3))

print("sounds written to", os.path.abspath(OUT))
