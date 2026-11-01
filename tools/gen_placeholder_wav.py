#!/usr/bin/env python3
"""Generate the placeholder cues in assets/audio. No samples are copied in."""

import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"


def _write(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        frames = bytearray()
        peak = 0
        for sample in samples:
            clamped = max(-1.0, min(1.0, sample))
            peak = max(peak, abs(clamped))
            frames += struct.pack("<h", int(clamped * 32767))
        handle.writeframes(frames)
    if peak < 0.05:
        raise SystemExit(f"{path.name} is silent")


def _tone(freq: float, seconds: float, volume: float = 0.35) -> list[float]:
    count = int(RATE * seconds)
    samples: list[float] = []
    for i in range(count):
        t = i / RATE
        attack = min(1.0, t / 0.012)
        release = min(1.0, (seconds - t) / 0.04)
        env = max(0.0, min(attack, release))
        samples.append(volume * env * math.sin(2.0 * math.pi * freq * t))
    return samples


def _music(seconds: float = 8.0) -> list[float]:
    count = int(RATE * seconds)
    samples: list[float] = []
    for i in range(count):
        t = i / RATE
        pulse = 0.65 + 0.35 * math.sin(2.0 * math.pi * t / 2.0)
        chord = (
            math.sin(2.0 * math.pi * 220.0 * t)
            + 0.5 * math.sin(2.0 * math.pi * 277.0 * t)
            + 0.35 * math.sin(2.0 * math.pi * 330.0 * t)
        ) / 1.85
        samples.append(0.28 * pulse * chord)
    return samples


def _drone(seconds: float = 8.0) -> list[float]:
    count = int(RATE * seconds)
    samples: list[float] = []
    for i in range(count):
        t = i / RATE
        tone = (
            0.6 * math.sin(2.0 * math.pi * 110.0 * t)
            + 0.25 * math.sin(2.0 * math.pi * 164.8 * t)
        )
        samples.append(0.16 * tone)
    return samples


def main() -> None:
    cues = {
        "harvest.wav": _tone(620.0, 0.18, 0.4),
        "buy.wav": _tone(494.0, 0.09, 0.32) + _tone(740.0, 0.12, 0.28),
        "hit.wav": _tone(140.0, 0.07, 0.45),
        "rebirth.wav": _tone(392.0, 0.14, 0.3) + _tone(523.0, 0.14, 0.3) + _tone(659.0, 0.18, 0.32),
        "press.wav": _tone(988.0, 0.045, 0.22),
        "panel.wav": _tone(311.0, 0.14, 0.3),
        "music.wav": _music(8.0),
        "ambience.wav": _drone(8.0),
    }
    for name, samples in cues.items():
        _write(OUT / name, samples)
        print(f"{name} {len(samples) / RATE:.3f}s")


if __name__ == "__main__":
    main()
