#!/usr/bin/env python3
"""Synthesise placeholder sound effects and a music bed for TCGRPG Stories.

Every sound here is a stand-in made from sine waves and filtered noise, so the
pack opening has timing and feel before real foley is recorded. Replace any
file in audio/sfx/ with a real recording of the same name and the game picks
it up unchanged.

Usage: python3 tools/generate_placeholder_audio.py   (needs numpy)
"""
from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "audio" / "sfx"
SR = 22050
rng = np.random.default_rng(7)


def t_axis(seconds: float) -> np.ndarray:
    return np.arange(int(SR * seconds)) / SR


def env_exp(n: int, decay: float) -> np.ndarray:
    return np.exp(-np.arange(n) / SR * decay)


def lowpass(x: np.ndarray, alpha: float) -> np.ndarray:
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def highpass(x: np.ndarray, alpha: float) -> np.ndarray:
    return x - lowpass(x, alpha)


def tone(freq: float, seconds: float, decay: float = 3.0, harmonics=(1.0, 0.3, 0.12)) -> np.ndarray:
    t = t_axis(seconds)
    y = sum(a * np.sin(2 * np.pi * freq * (i + 1) * t) for i, a in enumerate(harmonics))
    return y * env_exp(len(t), decay)


def attack(x: np.ndarray, seconds: float) -> np.ndarray:
    n = min(len(x), int(SR * seconds))
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    return x


def mix(*parts: np.ndarray) -> np.ndarray:
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def at(x: np.ndarray, seconds: float) -> np.ndarray:
    return np.concatenate([np.zeros(int(SR * seconds)), x])


def note(semitones_from_a4: float) -> float:
    return 440.0 * 2 ** (semitones_from_a4 / 12)


def write(name: str, x: np.ndarray, peak: float = 0.8) -> None:
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fade = min(len(x), 200)
    x[-fade:] *= np.linspace(1, 0, fade)
    data = (x * 32767).astype("<i2").tobytes()
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print(f"wrote audio/sfx/{name}.wav ({len(x) / SR:.2f}s)")


def crinkle() -> np.ndarray:
    n = int(SR * 0.14)
    x = np.zeros(n)
    for _ in range(26):
        p = rng.integers(0, n - 300)
        ln = rng.integers(40, 260)
        x[p:p + ln] += rng.normal(0, 1, ln) * env_exp(ln, 300) * rng.uniform(0.3, 1)
    return highpass(x, 0.35)


def rip() -> np.ndarray:
    n = int(SR * 0.5)
    noise = rng.normal(0, 1, n)
    grit = (rng.random(n) < 0.04) * rng.normal(0, 3, n)
    x = highpass(noise + grit, 0.25)
    e = np.minimum(1, np.arange(n) / (SR * 0.03)) * env_exp(n, 6)
    return x * e


def snap() -> np.ndarray:
    n = int(SR * 0.08)
    click = highpass(rng.normal(0, 1, n), 0.5) * env_exp(n, 160)
    body = np.sin(2 * np.pi * 1800 * t_axis(0.08)) * env_exp(n, 90) * 0.5
    return click + body


def whoosh(seconds=0.4) -> np.ndarray:
    n = int(SR * seconds)
    x = lowpass(rng.normal(0, 1, n), 0.08)
    shape = np.sin(np.linspace(0, np.pi, n)) ** 2
    return x * shape


def sleeve() -> np.ndarray:
    n = int(SR * 0.28)
    x = highpass(lowpass(rng.normal(0, 1, n), 0.3), 0.05)
    return x * np.sin(np.linspace(0, np.pi, n)) ** 1.5


def page() -> np.ndarray:
    n = int(SR * 0.32)
    x = highpass(rng.normal(0, 1, n), 0.2) * (np.sin(np.linspace(0, np.pi, n)) ** 3)
    return mix(x, at(snap() * 0.3, 0.26))


def chime() -> np.ndarray:
    return mix(tone(note(19), 1.4, 2.5, (1, 0.2, 0.05)), at(tone(note(26), 1.2, 3, (1, 0.15)), 0.08) * 0.7)


def sparkle() -> np.ndarray:
    parts = [at(tone(note(24 + s), 0.6, 6, (1, 0.1)) * 0.6, i * 0.06) for i, s in enumerate([0, 4, 7, 12, 16])]
    return mix(*parts)


def chord(root=3, seconds=2.2, quality=(0, 4, 7, 12)) -> np.ndarray:
    parts = [attack(tone(note(root + q), seconds, 1.2, (1, 0.35, 0.15, 0.05)), 0.25) for q in quality]
    rise = attack(whoosh(0.6), 0.5) * 0.4
    return mix(rise, at(mix(*parts), 0.35))


def choir() -> np.ndarray:
    seconds = 2.6
    t = t_axis(seconds)
    y = np.zeros(len(t))
    for q in (0, 4, 7, 12, 16):
        f = note(q - 9)
        for det in (-0.4, 0.0, 0.4):
            vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t + q)
            phase = 2 * np.pi * np.cumsum(f * vib + det) / SR
            y += np.sin(phase) * 0.5 + 0.18 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
    y = lowpass(y, 0.2)
    e = np.minimum(1, t / 0.4) * np.exp(-np.maximum(0, t - 1.4) * 2.5)
    return y * e


def fanfare() -> np.ndarray:
    notes = [(0, 0.0), (4, 0.12), (7, 0.24), (12, 0.36)]
    arp = [at(tone(note(n + 3), 0.4, 5, (1, 0.5, 0.25)), s) for n, s in notes]
    big = at(mix(*[tone(note(3 + q), 2.4, 1.0, (1, 0.5, 0.3, 0.1)) for q in (0, 4, 7, 12, 16, 19)]), 0.5)
    return mix(*arp, big, at(sparkle() * 0.5, 0.55))


def thump() -> np.ndarray:
    t = t_axis(0.45)
    f = 90 * np.exp(-t * 6) + 40
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase) * env_exp(len(t), 7) + lowpass(rng.normal(0, 1, len(t)), 0.05) * env_exp(len(t), 25) * 0.6


def shockwave() -> np.ndarray:
    return mix(thump(), whoosh(0.9) * 0.8, at(sparkle() * 0.4, 0.15))


def till() -> np.ndarray:
    drawer = lowpass(rng.normal(0, 1, int(SR * 0.25)), 0.15) * env_exp(int(SR * 0.25), 10)
    return mix(drawer, at(tone(note(23), 0.9, 4, (1, 0.4)), 0.12), at(tone(note(28), 0.9, 4, (1, 0.4)), 0.2))


def bell() -> np.ndarray:
    return mix(tone(note(15), 1.0, 4, (1, 0.6, 0.3)), at(tone(note(15), 0.8, 5, (1, 0.6, 0.3)) * 0.6, 0.16))


def cheer() -> np.ndarray:
    n = int(SR * 2.0)
    base = lowpass(rng.normal(0, 1, n), 0.25)
    mod = lowpass(rng.random(n), 0.0015) * 3
    voices = np.zeros(n)
    t = t_axis(2.0)
    for _ in range(14):
        f = rng.uniform(220, 520)
        start = rng.uniform(0, 0.6)
        voices += np.sin(2 * np.pi * f * t * (1 + 0.05 * np.sin(2 * np.pi * 3 * t))) * (t > start) * rng.uniform(0.1, 0.3)
    shape = np.minimum(1, t / 0.3) * np.exp(-np.maximum(0, t - 1.1) * 3)
    return (base * mod + lowpass(voices, 0.3)) * shape


def tick() -> np.ndarray:
    return snap()[: int(SR * 0.03)] * 0.5


def music_bed() -> np.ndarray:
    """A soft 8-bar pad loop (Cmaj7 - Am7 - Fmaj7 - G6), 16 seconds."""
    bar = 4.0
    prog = [(-9, (0, 4, 7, 11)), (0, (0, 3, 7, 10)), (-4, (0, 4, 7, 11)), (-2, (0, 4, 7, 9))]
    t = t_axis(bar)
    out = []
    for root, quality in prog:
        y = np.zeros(len(t))
        for q in quality:
            f = note(root + q - 12)
            y += np.sin(2 * np.pi * f * t) * 0.6 + np.sin(2 * np.pi * f * 2.003 * t) * 0.12
        swell = np.sin(np.linspace(0, np.pi, len(t))) ** 0.6
        out.append(lowpass(y, 0.12) * swell)
        # tiny "music box" melody note per bar
    pad = np.concatenate(out)
    melody = np.zeros_like(pad)
    for i, s in enumerate([7, 4, 0, 4, 12, 11, 7, 9]):
        start = int(i * SR * 2.0)
        m = tone(note(s + 3), 1.8, 2.5, (1, 0.05)) * 0.25
        melody[start:start + len(m)] += m[: len(melody) - start]
    return pad + melody


def main() -> None:
    write("crinkle", crinkle(), 0.5)
    write("rip", rip(), 0.75)
    write("snap", snap(), 0.6)
    write("tick", tick(), 0.4)
    write("whoosh", whoosh(), 0.5)
    write("sleeve", sleeve(), 0.5)
    write("page", page(), 0.5)
    write("chime", chime(), 0.6)
    write("sparkle", sparkle(), 0.5)
    write("chord", chord(), 0.7)
    write("choir", choir(), 0.7)
    write("fanfare", fanfare(), 0.8)
    write("thump", thump(), 0.9)
    write("shockwave", shockwave(), 0.85)
    write("till", till(), 0.6)
    write("bell", bell(), 0.5)
    write("cheer", cheer(), 0.7)
    write("music_bed", music_bed(), 0.35)


if __name__ == "__main__":
    main()
