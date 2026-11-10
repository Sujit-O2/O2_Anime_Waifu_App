#!/usr/bin/env python3
"""Generate procedural ambient loops for FEAT-VOX-003 (no external audio).

Creates seamless-ish 120s mono WAV loops in assets/sounds/ambient/:
  rain.wav        filtered noise patter
  thunderstorm.wav rain + low rumble bursts
  cafe.wav        band-passed murmur (slow random envelope)
  campfire.wav    low bed + random crackle pops

Synthesis is brown/pink-noise based (numpy). Run with system python:
  /usr/bin/python3 tool/generate_ambient.py
Then compress to OGG (WAV loops are ~10MB each):
  cd assets/sounds/ambient && for f in rain thunderstorm cafe campfire; do
    ffmpeg -y -v error -i $f.wav -c:a libvorbis -q:a 4 $f.ogg && rm $f.wav
  done
"""
import os
import wave

import numpy as np

SR = 44100
SECS = 120
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "..", "assets", "sounds", "ambient")
rng = np.random.default_rng(42)


def write_wav(name, samples):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    peak = np.max(np.abs(samples))
    if peak > 0:
        samples = samples / peak * 0.85
    data = (samples * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(f"{name}: {os.path.getsize(path) // 1024}KB")


def lowpass(x, alpha):
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def pinkish(n, alpha):
    white = rng.standard_normal(n)
    return lowpass(white, alpha)


def crossfade_ends(x, fade=SR):
    """Blend last `fade` samples into the first so the loop is seamless."""
    x = x.copy()
    x[:fade] = x[:fade] * 0.5 + x[-fade:] * 0.5 * np.linspace(0, 1, fade) \
        + x[:fade] * 0.5 * np.linspace(1, 0, fade)
    return x


def main():
    n = SR * SECS
    # --- rain: two lowpass layers + patter ---
    rain = pinkish(n, 0.08) * 0.7 + pinkish(n, 0.35) * 0.3
    patter = pinkish(n, 0.6) * 0.15
    rain = crossfade_ends(rain + patter)

    # --- thunderstorm: rain bed + rumble bursts ---
    thunder = rain.copy()
    for _ in range(7):
        start = rng.integers(0, n - SR * 6)
        dur = int(rng.integers(SR * 2, SR * 6))
        env = np.hanning(dur) ** 2
        thunder[start:start + dur] += pinkish(dur, 0.02) * env * 1.8
    thunder = crossfade_ends(thunder)

    # --- cafe: band murmur with slow envelope ---
    murmur = pinkish(n, 0.12) * 0.8
    env = 0.6 + 0.4 * np.sin(np.linspace(0, 40 * np.pi, n) + rng.standard_normal(n).cumsum() * 0.002)
    cafe = crossfade_ends(murmur * np.abs(env))

    # --- campfire: low bed + crackles ---
    fire = pinkish(n, 0.05) * 0.5
    for _ in range(260):
        pos = rng.integers(0, n - 200)
        length = int(rng.integers(3, 60))
        fire[pos:pos + length] += rng.standard_normal(length) * \
            np.hanning(length) * rng.uniform(0.3, 1.0)
    fire = crossfade_ends(fire)

    write_wav("rain.wav", rain)
    write_wav("thunderstorm.wav", thunder)
    write_wav("cafe.wav", cafe)
    write_wav("campfire.wav", fire)


if __name__ == "__main__":
    main()
