#!/usr/bin/env python3
"""Deterministic ballistic & tactical SFX generator for Switchyard (CF PC feel).

Generates crisp, punchy, non-proprietary 22050 Hz mono 16-bit WAVs directly into
audio/generated/ using only the Python standard library (zero extra deps in CI).
Run in CI right before `godot --headless --import` to avoid Git LFS churn.
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "audio" / "generated"


def env(t: float, attack: float, decay: float) -> float:
    a = min(1.0, t / attack) if attack > 0.0 else 1.0
    return a * math.exp(-t / max(decay, 1e-5))


def lp(prev: float, x: float, cutoff: float) -> float:
    a = 1.0 - math.exp(-math.tau * cutoff / RATE)
    return prev + a * (x - prev)


def hp(prev_x: float, prev_y: float, x: float, cutoff: float) -> float:
    rc = 1.0 / max(math.tau * cutoff, 1e-4)
    dt = 1.0 / RATE
    alpha = rc / (rc + dt)
    return alpha * (prev_y + x - prev_x)


def save_wav(name: str, samples: list[float]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.92 / peak if peak > 0.92 else 1.0
    pcm = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * scale))
        pcm += struct.pack("<h", int(round(v * 32767.0)))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(RATE)
        wf.writeframes(bytes(pcm))


def ballistic_shot(rng: random.Random, length: float, punch_f0: float, punch_f1: float,
                   crack_cut: float, body_decay: float, tail_decay: float, gain: float) -> list[float]:
    n = int(length * RATE)
    out = [0.0] * n
    phase = 0.0
    n_lp = 0.0
    t_lp = 0.0
    px = py = 0.0
    for i in range(n):
        t = i / RATE
        # 1. Supersonic transient crack (band-limited sharp burst)
        raw = rng.uniform(-1.0, 1.0)
        n_lp = lp(n_lp, raw, crack_cut)
        crack = hp(px, py, n_lp, 450.0)
        px, py = n_lp, crack
        # 2. Chest thump (short pitch-dropping mechanical punch)
        f = punch_f1 + (punch_f0 - punch_f1) * math.exp(-t / 0.025)
        phase += math.tau * f / RATE
        punch = math.sin(phase) * env(t, 0.001, body_decay)
        # 3. Room / barrel tail (warm low-passed noise)
        t_lp = lp(t_lp, rng.uniform(-1.0, 1.0), 1200.0 * math.exp(-t / 0.14) + 320.0)
        tail = t_lp * env(t, 0.004, tail_decay)
        s = (crack * 1.15 * env(t, 0.0004, 0.026) + punch * 0.72 + tail * 0.58) * gain
        # Soft saturation for classic tactical crunch
        out[i] = math.tanh(s * 1.35)
    return out


def reload_mech(rng: random.Random) -> list[float]:
    length = 0.72
    n = int(length * RATE)
    out = [0.0] * n
    events = [(0.02, 1650.0, 0.032, 0.65), (0.28, 1280.0, 0.04, 0.85), (0.50, 2150.0, 0.045, 0.95)]
    for start, freq, dec, amp in events:
        i0 = int(start * RATE)
        phase = 0.0
        n_lp = 0.0
        for i in range(i0, min(n, i0 + int(0.11 * RATE))):
            t = (i - i0) / RATE
            phase += math.tau * (freq + 380.0 * math.exp(-t / 0.01)) / RATE
            n_lp = lp(n_lp, rng.uniform(-1.0, 1.0), 4200.0)
            out[i] += (math.sin(phase) * 0.35 + n_lp * 0.65) * env(t, 0.0004, dec) * amp
    return out


def mech_click(rng: random.Random, freq: float, length: float, amp: float = 0.85) -> list[float]:
    n = int(length * RATE)
    out = [0.0] * n
    phase = 0.0
    n_lp = 0.0
    for i in range(n):
        t = i / RATE
        phase += math.tau * freq / RATE
        n_lp = lp(n_lp, rng.uniform(-1.0, 1.0), 4800.0)
        out[i] = (math.sin(phase) * 0.45 + n_lp * 0.55) * env(t, 0.0003, length * 0.25) * amp
    return out


def tactical_step(rng: random.Random, variant: float, soft: bool = False) -> list[float]:
    length = 0.12 if soft else 0.14
    n = int(length * RATE)
    out = [0.0] * n
    phase = 0.0
    n_lp = 0.0
    base_f = (68.0 if soft else 86.0) + variant * 24.0
    cut = (700.0 if soft else 1600.0) + variant * 400.0
    gain = 0.55 if soft else 0.85
    for i in range(n):
        t = i / RATE
        phase += math.tau * base_f / RATE
        n_lp = lp(n_lp, rng.uniform(-1.0, 1.0), cut)
        out[i] = (math.sin(phase) * 0.65 * env(t, 0.002, 0.028) + n_lp * 0.6 * env(t, 0.0008, 0.02)) * gain
    return out


def main() -> None:
    rng = random.Random(20092014)
    # Crisp classic ballistic firearms (replacing sci-fi energy sine sweeps)
    save_wav("pulse_rifle", ballistic_shot(rng, 0.20, 210.0, 72.0, 5200.0, 0.045, 0.085, 1.15))
    save_wav("burst_rifle", ballistic_shot(rng, 0.22, 165.0, 58.0, 4400.0, 0.055, 0.095, 1.30))
    save_wav("flux_smg", ballistic_shot(rng, 0.14, 240.0, 95.0, 5600.0, 0.032, 0.055, 0.95))
    save_wav("mag_pistol", ballistic_shot(rng, 0.28, 175.0, 62.0, 4800.0, 0.06, 0.11, 1.35))
    save_wav("scatter_gun", ballistic_shot(rng, 0.42, 130.0, 44.0, 3800.0, 0.09, 0.18, 1.50))
    save_wav("rail_sniper", ballistic_shot(rng, 0.65, 145.0, 42.0, 6200.0, 0.11, 0.26, 1.60))
    # Crisp tactical feedback & combat foley
    save_wav("reload", reload_mech(rng))
    save_wav("reload_shell", mech_click(rng, 1150.0, 0.06, 0.85))
    save_wav("switch", mech_click(rng, 1520.0, 0.055, 0.80))
    save_wav("hit_marker", mech_click(rng, 2600.0, 0.04, 0.75))
    save_wav("kill_confirm", _kill_confirm(rng))
    save_wav("land", _land_thud(rng))
    save_wav("melee", _knife_slash(rng))
    save_wav("melee_hit", _melee_impact(rng))
    save_wav("explosion", _tactical_boom(rng))
    # Varied crisp combat boots footsteps
    for idx, v in enumerate((0.0, 0.4, 0.8), 1):
        save_wav(f"footstep_{idx}", tactical_step(rng, v, soft=False))
        save_wav(f"footstep_ally_{idx}", tactical_step(rng, v, soft=True))
    print(f"gen_tactical_sounds: wrote tactical ballistic WAVs to {OUT}")


def _kill_confirm(rng: random.Random) -> list[float]:
    n = int(0.28 * RATE)
    out = [0.0] * n
    for start, f, dec, amp in ((0.0, 1480.0, 0.05, 0.65), (0.045, 2220.0, 0.08, 0.75)):
        i0 = int(start * RATE)
        for i in range(i0, n):
            t = (i - i0) / RATE
            out[i] += math.sin(math.tau * f * t) * env(t, 0.001, dec) * amp
    return out


def _land_thud(rng: random.Random) -> list[float]:
    n = int(0.24 * RATE)
    out = [0.0] * n
    phase = 0.0
    n_lp = 0.0
    for i in range(n):
        t = i / RATE
        phase += math.tau * (78.0 - 28.0 * min(1.0, t / 0.12)) / RATE
        n_lp = lp(n_lp, rng.uniform(-1.0, 1.0), 820.0)
        out[i] = math.tanh((math.sin(phase) * 0.9 * env(t, 0.002, 0.065) + n_lp * 0.65 * env(t, 0.001, 0.035)) * 1.15)
    return out


def _knife_slash(rng: random.Random) -> list[float]:
    n = int(0.18 * RATE)
    out = [0.0] * n
    n_lp = 0.0
    for i in range(n):
        t = i / RATE
        u = t / 0.18
        n_lp = lp(n_lp, rng.uniform(-1.0, 1.0), 1200.0 + 3000.0 * math.sin(math.pi * u))
        out[i] = n_lp * 0.95 * math.sin(math.pi * u)
    return out


def _melee_impact(rng: random.Random) -> list[float]:
    n = int(0.16 * RATE)
    out = [0.0] * n
    phase = 0.0
    n_lp = 0.0
    for i in range(n):
        t = i / RATE
        phase += math.tau * (160.0 * math.exp(-t / 0.04) + 55.0) / RATE
        n_lp = lp(n_lp, rng.uniform(-1.0, 1.0), 2600.0)
        out[i] = math.tanh((math.sin(phase) * 0.8 * env(t, 0.001, 0.045) + n_lp * 0.7 * env(t, 0.0006, 0.025)) * 1.2)
    return out


def _tactical_boom(rng: random.Random) -> list[float]:
    n = int(1.35 * RATE)
    out = [0.0] * n
    lp1 = lp2 = 0.0
    for i in range(n):
        t = i / RATE
        r = rng.uniform(-1.0, 1.0)
        lp1 = lp(lp1, r, 450.0 + 3200.0 * math.exp(-t / 0.045))
        lp2 = lp(lp2, lp1, 160.0)
        out[i] = math.tanh((lp1 * 0.9 * env(t, 0.0015, 0.22) + lp2 * 2.4 * env(t, 0.008, 0.45)) * 1.25)
    return out


if __name__ == "__main__":
    main()
