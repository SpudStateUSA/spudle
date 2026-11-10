#!/usr/bin/env python3
"""The shipped bed is the CC0 EmptyCity track. This script must not replace it."""

import math
import struct
import subprocess
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WAV = ROOT / "assets" / "audio" / "music_bed.wav"
OGG = ROOT / "assets" / "audio" / "music.ogg"
RATE = 44100
SECONDS = 16


def main() -> None:
    raise SystemExit("music.ogg is the CC0 EmptyCity track. See docs/ASSET_LICENSES.md.")
    frames = SECONDS * RATE
    # Every frequency completes a whole number of cycles, so the loop has no click.
    tones = (
        (110.0, 0.16),
        (165.0, 0.10),
        (220.0, 0.08),
        (330.0, 0.04),
    )
    WAV.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(WAV), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        for i in range(frames):
            t = i / RATE
            sample = 0.0
            for freq, gain in tones:
                sample += gain * math.sin(2.0 * math.pi * freq * t)
            sample = max(-1.0, min(1.0, sample))
            handle.writeframes(struct.pack("<h", int(sample * 28000)))
    subprocess.check_call(
        [
            "ffmpeg",
            "-y",
            "-i",
            str(WAV),
            "-c:a",
            "libvorbis",
            "-q:a",
            "4",
            str(OGG),
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    WAV.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
