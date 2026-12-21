#!/usr/bin/env python3
"""Fabrique les bruitages et la petite musique du jeu (sons originaux, synthétisés).

    python3 game/tools/generer_sons.py

Écrit des .wav (bruitages) et un .ogg (musique, nécessite ffmpeg) dans game/assets/sons/.
Relancer le script régénère exactement les mêmes sons.
"""
import os, subprocess, wave
import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sons")
rng = np.random.default_rng(7)


def note(freq, dur, kind="sine", vol=0.5, attack=0.005, decay=None):
    t = np.arange(int(RATE * dur)) / RATE
    if kind == "sine":
        w = np.sin(2 * np.pi * freq * t)
    elif kind == "triangle":
        w = 2 * np.abs(2 * ((freq * t) % 1) - 1) - 1
    elif kind == "square":
        w = np.sign(np.sin(2 * np.pi * freq * t)) * 0.6
    else:
        raise ValueError(kind)
    env = np.minimum(1, t / attack) if attack > 0 else np.ones_like(t)
    env *= np.exp(-t * (decay if decay is not None else 4.0 / dur))
    return w * env * vol


def mix(length, parts):
    out = np.zeros(int(RATE * length))
    for start, sig in parts:
        i = int(RATE * start)
        sig = sig[: len(out) - i]
        out[i : i + len(sig)] += sig
    return out


def hz(n):  # n : demi-tons depuis le la 440
    return 440.0 * 2 ** (n / 12)


def save_wav(name, sig):
    sig = np.clip(sig / max(1e-6, np.abs(sig).max()) * 0.85, -1, 1)
    data = (sig * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(data)


def noise(dur, vol=0.5, lowpass=0.2):
    n = rng.uniform(-1, 1, int(RATE * dur))
    y = np.zeros_like(n)
    for i in range(1, len(n)):
        y[i] = y[i - 1] + lowpass * (n[i] - y[i - 1])
    return y * vol


# --- Bruitages --------------------------------------------------------------
save_wav("etincelle", mix(0.45, [(0, note(hz(19), 0.25, "sine", 0.5)), (0.07, note(hz(26), 0.38, "sine", 0.5)),
                                (0.07, note(hz(38), 0.2, "sine", 0.12))]))
t = np.arange(int(RATE * 0.22)) / RATE
swish = noise(0.22, 1.0, 0.35) * np.sin(np.pi * t / 0.22) ** 2
save_wav("coupe", mix(0.3, [(0, swish), (0.12, noise(0.15, 0.5, 0.08) * np.exp(-t[: int(RATE * 0.15)] * 25))]))
save_wav("bonne", mix(0.7, [(0.00, note(hz(3), 0.3, "triangle", 0.5)), (0.08, note(hz(7), 0.3, "triangle", 0.5)),
                            (0.16, note(hz(10), 0.3, "triangle", 0.5)), (0.24, note(hz(15), 0.45, "triangle", 0.6))]))
save_wav("erreur", mix(0.45, [(0, note(hz(-2), 0.18, "triangle", 0.5)), (0.14, note(hz(-6), 0.3, "triangle", 0.45))]))
save_wav("clic", note(hz(22), 0.06, "sine", 0.5, decay=60))
save_wav("recompense", mix(1.4, [(i * 0.07, note(hz(15 + s), 0.5, "triangle", 0.35)) for i, s in enumerate([0, 4, 7, 12, 16, 19])]
                         + [(0.5, note(hz(15), 0.9, "triangle", 0.3)), (0.5, note(hz(19), 0.9, "triangle", 0.3)),
                            (0.5, note(hz(22), 0.9, "triangle", 0.3)), (0.5, note(hz(27), 0.9, "sine", 0.25))]))
save_wav("pont", mix(0.9, [(i * 0.16, noise(0.12, 0.6, 0.05) * np.exp(-np.arange(int(RATE * 0.12)) / RATE * 30)
                             + note(hz(-17 + i * 2), 0.12, "sine", 0.6, decay=30)) for i in range(5)]))
save_wav("ouvre", mix(0.6, [(0, note(hz(-5), 0.12, "square", 0.25, decay=25)), (0.1, note(hz(7), 0.5, "sine", 0.4)),
                            (0.18, note(hz(14), 0.4, "sine", 0.35))]))

# --- Musique : une petite boucle douce (gamme pentatonique, 100 battements/min) ---
BPM = 100
beat = 60 / BPM
bars = 8
length = bars * 4 * beat
melody = [  # (battement, demi-tons depuis le do, durée en battements)
    (0, 0, 1), (1, 4, 1), (2, 7, 1), (3, 9, 1), (4, 7, 2), (6, 4, 1), (7, 2, 1),
    (8, 0, 1), (9, 2, 1), (10, 4, 2), (12, 2, 1), (13, 0, 1), (14, -3, 2),
    (16, 0, 1), (17, 4, 1), (18, 7, 1), (19, 12, 1), (20, 9, 2), (22, 7, 1), (23, 9, 1),
    (24, 7, 1), (25, 4, 1), (26, 2, 1), (27, 4, 1), (28, 0, 3),
]
bass = [0, 0, -3, -3, -7, -7, -5, -5]   # une note de basse par mesure
parts = []
for b, n, d in melody:
    parts.append((b * beat, note(hz(n + 3), d * beat * 0.95, "triangle", 0.28, attack=0.01, decay=2.5)))
    parts.append((b * beat, note(hz(n + 15), d * beat * 0.6, "sine", 0.05, decay=4)))   # léger écho aigu
for bar in range(bars):
    root = bass[bar] + 3 - 24
    for k in range(4):
        parts.append(((bar * 4 + k) * beat, note(hz(root + (7 if k % 2 else 0)), beat * 0.9, "sine", 0.22, attack=0.01, decay=3)))
    for k in range(8):
        parts.append(((bar * 4 + k * 0.5) * beat, noise(0.05, 0.05 if k % 2 else 0.08, 0.6) * np.exp(-np.arange(int(RATE * 0.05)) / RATE * 80)))
song = mix(length, parts)
sig = np.clip(song / np.abs(song).max() * 0.7, -1, 1)
tmp = os.path.join(OUT, "_musique.wav")
with wave.open(tmp, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((sig * 32767).astype("<i2").tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "2",
                os.path.join(OUT, "musique.ogg")], check=True)
os.remove(tmp)
print("Sons écrits dans", os.path.normpath(OUT))
