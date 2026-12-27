#!/usr/bin/env python3
"""Renders every sound effect and ambience loop of the game to OGG files.

    python3 tools/audio/make_sfx.py [--model DIR] [name ...]

Writes assets/audio/sfx/<name>_<n>.ogg (one file per variant; the game
picks among them so that no two blows sound alike), assets/audio/ambience/
<name>.ogg (seamless loops) and assets/audio/sfx/index.json, which tells the
game how many variants each effect has.

Everything is synthesised here with numpy, except the human cries, shouts
and the talk of the feast, which are spoken by the Kokoro text-to-speech
model (as for the dialogue, see make_voices.py) and then roughened. Nothing
is a recording. A run is deterministic: the same code writes the same files.

Needs: pip install numpy scipy kokoro-onnx; ffmpeg with libvorbis; the
Kokoro model files (kokoro-v1.0.onnx, voices-v1.0.bin) in --model.
"""

import argparse
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
SFX_OUT = ROOT / "assets" / "audio" / "sfx"
AMB_OUT = ROOT / "assets" / "audio" / "ambience"
SR = 44100
TAU = 2.0 * np.pi

rng = np.random.default_rng(0)
_kokoro = None
_model_dir = Path("/opt/kokoro")


# --- building blocks ---------------------------------------------------------------

def n_(sec: float) -> int:
    return max(int(round(sec * SR)), 1)


def t_(n: int) -> np.ndarray:
    return np.arange(n) / SR


def noise(n: int) -> np.ndarray:
    return rng.standard_normal(n)


def drift(n: int, hz: float) -> np.ndarray:
    """Slow random wandering with unit spread: gusts, the surge of a crowd."""
    g = lp(noise(n + n_(4.0 / hz)), hz, 1)[n_(4.0 / hz):]
    return g / max(g.std(), 1e-9)


def pad(x: np.ndarray, n: int) -> np.ndarray:
    out = np.zeros(n)
    out[: min(n, x.size)] = x[:n]
    return out


def place(dst: np.ndarray, src: np.ndarray, at: float, gain: float = 1.0) -> None:
    i = n_(at) if at > 0 else 0
    if i >= dst.shape[0]:
        return
    m = min(src.shape[0], dst.shape[0] - i)
    dst[i:i + m] += src[:m] * gain


def env(n: int, attack: float, decay: float) -> np.ndarray:
    t = t_(n)
    rise = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    return rise * np.exp(-np.maximum(t - attack, 0.0) / decay)


def swell(n: int, peak: float, sharp: float = 3.0) -> np.ndarray:
    """Rises to a peak at fraction [peak] of its length, then falls."""
    k = np.linspace(0.0, 1.0, n)
    up = (k / peak) ** sharp
    down = ((1.0 - k) / (1.0 - peak)) ** (sharp * 0.6)
    return np.where(k < peak, up, down)


def lp(x: np.ndarray, fc: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, min(fc, SR * 0.45), "low", fs=SR, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def hp(x: np.ndarray, fc: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, fc, "high", fs=SR, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def bp(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, [lo, min(hi, SR * 0.45)], "band", fs=SR, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def peak_eq(x: np.ndarray, f: float, q: float, gain: float) -> np.ndarray:
    b, a = signal.iirpeak(f, q, fs=SR)
    return x + (gain - 1.0) * signal.lfilter(b, a, x, axis=0)


def sweep(x: np.ndarray, freqs: np.ndarray, q: float) -> np.ndarray:
    """A resonant band-pass whose centre follows [freqs] (one value per sample)."""
    out = np.zeros_like(x)
    zi = np.zeros(2)
    block = 96
    for i in range(0, x.size, block):
        f = float(np.clip(freqs[min(i + block // 2, x.size - 1)], 40.0, SR * 0.44))
        b, a = signal.iirpeak(f, q, fs=SR)
        out[i:i + block], zi = signal.lfilter(b, a, x[i:i + block], zi=zi)
    return out


def thump(dur: float, f0: float, f1: float, drop: float, decay: float) -> np.ndarray:
    """A body blow or a fall: a sine that sags in pitch as it dies."""
    n = n_(dur)
    t = t_(n)
    f = f1 + (f0 - f1) * np.exp(-t / drop)
    return np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t / decay) * env(n, 0.0015, 10.0)


def punch(dur: float, f0: float, f1: float, drop: float, decay: float, drive: float = 3.0) -> np.ndarray:
    """A thump driven hard, so that its overtones carry the blow on a phone
    speaker that cannot play the fundamental itself."""
    x = thump(dur, f0, f1, drop, decay)
    return np.tanh(drive * x) / np.tanh(drive)


def modes(dur: float, freqs, amps, decays, beat: float = 0.0) -> np.ndarray:
    """Struck resonances. [beat] splits each into two close partials, as in
    real metal, so the ring shimmers instead of sitting still."""
    n = n_(dur)
    t = t_(n)
    out = np.zeros(n)
    for f, a, d in zip(freqs, amps, decays):
        if f >= SR * 0.45:
            continue
        ph = rng.uniform(0.0, TAU)
        if beat > 0.0:
            out += a * 0.5 * np.sin(TAU * f * (1.0 - beat) * t + ph) * np.exp(-t / d)
            out += a * 0.5 * np.sin(TAU * f * (1.0 + beat) * t + ph * 1.7) * np.exp(-t / (d * 0.85))
        else:
            out += a * np.sin(TAU * f * t + ph) * np.exp(-t / d)
    return out


# Partial ratios of a struck bronze shell (helmet, shield boss, spear socket).
BRONZE = [1.0, 1.53, 2.31, 2.72, 3.47, 4.05, 4.86, 5.62, 6.71]


def bronze(dur: float, base: float, decay: float, bright: float = 1.0) -> np.ndarray:
    freqs = [base * r * rng.uniform(0.985, 1.015) for r in BRONZE]
    amps = [(1.0 / (1.0 + i * 0.55)) * (bright ** i) for i in range(len(BRONZE))]
    decays = [decay * (1.0 / (1.0 + i * 0.35)) * rng.uniform(0.75, 1.15) for i in range(len(BRONZE))]
    return modes(dur, freqs, amps, decays, beat=0.0025)


def click(dur: float, lo: float, hi: float, decay: float) -> np.ndarray:
    n = n_(dur)
    return bp(noise(n), lo, hi) * env(n, 0.0004, decay)


def crackle(dur: float, rate: float, lo: float, hi: float, shape: np.ndarray = None) -> np.ndarray:
    """Sparse grains: gravel, tearing cloth, fire."""
    n = n_(dur)
    x = np.zeros(n)
    hits = rng.random(n) < rate / SR
    x[hits] = rng.standard_normal(hits.sum()) * rng.uniform(0.3, 1.0, hits.sum())
    x = bp(x, lo, hi)
    if shape is not None:
        x *= pad(shape, n)
    return x


def room(x: np.ndarray, seconds: float = 0.28, wet: float = 0.1, bright: float = 5000.0) -> np.ndarray:
    """A small space around a dry sound, so it does not sit in a vacuum."""
    m = n_(seconds)
    ir = rng.standard_normal(m) * np.exp(-6.9 * np.arange(m) / m)
    ir = lp(ir, bright)
    ir[: n_(0.006)] = 0.0
    ir /= np.sqrt(np.sum(ir * ir))
    tail = signal.fftconvolve(x, ir)
    out = np.zeros(tail.size)
    out[: x.size] = x
    return out + tail * wet


def finish(x: np.ndarray, level_db: float = -1.0, tail: float = 0.012) -> np.ndarray:
    """Clear the rumble no speaker plays, peak-normalise, trim silence at the
    end, and fade the last moment."""
    x = hp(x, 95.0)
    loud = np.flatnonzero(np.abs(x) > np.abs(x).max() * 0.002)
    if loud.size:
        x = x[: loud[-1] + 1]
    x = x / max(np.abs(x).max(), 1e-9) * 10 ** (level_db / 20.0)
    f = min(n_(tail), x.size // 4)
    x[-f:] *= np.linspace(1.0, 0.0, f)
    f = min(n_(0.0008), x.size // 4)
    x[:f] *= np.linspace(0.0, 1.0, f)
    return x


# --- combat ------------------------------------------------------------------------

def whoosh_thrust() -> np.ndarray:
    """A spear driven forward: short, low, the ash shaft hums through the air."""
    d = rng.uniform(0.22, 0.3)
    n = n_(d)
    k = np.linspace(0.0, 1.0, n)
    path = 380.0 + 1100.0 * np.sin(np.pi * k) ** 1.5 * rng.uniform(0.8, 1.2)
    air = sweep(noise(n), path, 2.2) * swell(n, rng.uniform(0.5, 0.65), 2.4)
    hum = bp(noise(n), 90.0, 220.0) * swell(n, 0.55, 3.0) * 0.6
    return finish(air + hum, -3.0)


def whoosh_slash() -> np.ndarray:
    """A sword cut: a bright swish with the whistle of the blade's edge."""
    d = rng.uniform(0.26, 0.34)
    n = n_(d)
    k = np.linspace(0.0, 1.0, n)
    top = rng.uniform(3200.0, 4400.0)
    path = 900.0 + (top - 900.0) * np.sin(np.pi * np.clip(k * 1.1, 0, 1)) ** 2
    air = sweep(noise(n), path, 3.0) * swell(n, rng.uniform(0.45, 0.6), 2.8)
    edge = sweep(noise(n), path * 0.92, 28.0) * swell(n, 0.55, 4.0) * 0.5
    return finish(air + edge, -3.0)


def whoosh_throw() -> np.ndarray:
    """A thrown spear going away: falling pitch and the flex of the shaft."""
    d = rng.uniform(0.6, 0.75)
    n = n_(d)
    t = t_(n)
    k = np.linspace(0.0, 1.0, n)
    path = 1900.0 * (1.0 - k) ** 1.3 + 420.0
    flex = 1.0 + 0.35 * np.sin(TAU * rng.uniform(11.0, 16.0) * t)
    x = sweep(noise(n), path, 2.6) * swell(n, 0.22, 2.0) * flex
    return finish(x, -3.0)


def wet(dur: float, start_hz: float, end_hz: float, decay: float) -> np.ndarray:
    """The squelch of a wound: a resonance that sinks while it gurgles."""
    n = n_(dur)
    t = t_(n)
    k = np.linspace(0.0, 1.0, n)
    path = end_hz + (start_hz - end_hz) * (1.0 - k) ** 2
    path = path * (1.0 + 0.18 * np.sin(TAU * rng.uniform(25.0, 45.0) * t + rng.uniform(0, TAU)))
    return sweep(noise(n), path, 7.0) * env(n, 0.004, decay)


def thud(dur: float, cutoff: float, decay: float, order: int = 4) -> np.ndarray:
    """A mass striking flesh or earth: noise through a steep low-pass, so it
    has weight but no pitch (a sine here would be a drum, not a body)."""
    n = n_(dur)
    return lp(noise(n), cutoff, order) * env(n, 0.0012, decay)


def squelch(dur: float, lo: float, hi: float, rate: float, decay: float) -> np.ndarray:
    """Wet tissue giving way: a quick shower of tiny resonant pops, each a
    small bubble or a tearing fibre, thinning out as it ends."""
    n = n_(dur)
    out = np.zeros(n)
    k = 0.0
    while True:
        k += rng.exponential(1.0 / rate)
        if k >= dur:
            break
        f = rng.uniform(lo, hi)
        m = n_(rng.uniform(0.004, 0.014))
        tt = t_(m)
        pop = np.sin(TAU * f * (1.0 + 0.6 * tt / max(tt[-1], 1e-6)) * tt) * np.exp(-tt / (m / SR * 0.35))
        place(out, pop * rng.uniform(0.3, 1.0) * np.exp(-k / decay), k)
    return out


def crunch(dur: float, decay: float) -> np.ndarray:
    """Bone or gristle breaking: a hard click, then dense brittle grains."""
    n = n_(dur)
    x = click(dur, 1800.0, 7000.0, 0.0025) * 1.4
    x += crackle(dur, 9000.0, 1500.0, 6500.0, env(n, 0.001, decay)) * 2.2
    return x


def hit_pierce() -> np.ndarray:
    """A spear point going in: the dull blow of the shaft's weight, the point
    tearing through, the wet give of the wound; through the ribs, a crack."""
    n = n_(0.5)
    x = np.zeros(n)
    place(x, thud(0.16, rng.uniform(260, 340), 0.045), 0.0, 1.3)
    place(x, thud(0.08, rng.uniform(900, 1300), 0.016), 0.0, 0.8)
    place(x, click(0.02, 1500.0, 6000.0, 0.004), 0.002, 0.35)
    place(x, squelch(0.28, 350.0, 1600.0, 260.0, 0.09), 0.008, 0.9)
    if rng.random() < 0.5:
        # Through a linen corslet: a short tearing crunch.
        place(x, crackle(0.06, 2500.0, 2000.0, 6500.0, env(n_(0.06), 0.002, 0.02)), 0.004, 0.7)
    if rng.random() < 0.4:
        place(x, crunch(0.07, 0.02), 0.01, 0.55)
    return finish(room(x, 0.22, 0.06), -1.0)


def hit_cut() -> np.ndarray:
    """A bronze blade biting: the slap of the edge on skin, the dull weight of
    the blow, the cut opening wet; now and then the blade meets bone."""
    n = n_(0.55)
    x = np.zeros(n)
    place(x, click(0.025, 1200.0, 7000.0, 0.005), 0.0, 1.0)
    place(x, thud(0.13, rng.uniform(380, 520), 0.035), 0.0, 1.1)
    place(x, squelch(0.22, 600.0, 2600.0, 380.0, 0.06), 0.006, 0.8)
    if rng.random() < 0.35:
        place(x, crunch(0.06, 0.015), 0.004, 0.5)
    for _ in range(rng.integers(2, 6)):
        # Spatter landing: a few small wet ticks after the blow.
        place(x, squelch(0.02, 900.0, 2400.0, 400.0, 0.01), rng.uniform(0.08, 0.3), rng.uniform(0.15, 0.3))
    return finish(room(x, 0.22, 0.06), -1.0)


def hit_head() -> np.ndarray:
    """A blow on the helmet: bronze rings out, or the boar's tusks clack."""
    n = n_(0.8)
    x = np.zeros(n)
    if rng.random() < 0.6:
        place(x, bronze(0.8, rng.uniform(950, 1350), rng.uniform(0.18, 0.32), 0.85), 0.0, 0.7)
    else:
        place(x, modes(0.2, [rng.uniform(850, 1000), rng.uniform(1600, 1900), rng.uniform(2700, 3100)],
                       [1.0, 0.6, 0.3], [0.03, 0.02, 0.012]), 0.0, 0.8)
    place(x, click(0.03, 1500.0, 7000.0, 0.005), 0.0, 1.0)
    # The skull inside it takes the blow: a dull knock, no ring.
    place(x, thud(0.12, 520.0, 0.03), 0.0, 1.0)
    return finish(room(x, 0.3, 0.08), -1.5)


def block() -> np.ndarray:
    """A blow taken on the shield: ox-hide over a wicker frame booms like a
    drum, the frame cracks, and the bronze boss or rim may ring."""
    n = n_(0.9)
    x = np.zeros(n)
    f0 = rng.uniform(150.0, 195.0)
    place(x, modes(0.4, [f0, f0 * 1.59, f0 * 2.14, f0 * 2.65, f0 * 3.16], [1.0, 0.7, 0.5, 0.35, 0.2],
                   [0.12, 0.09, 0.07, 0.05, 0.04]), 0.0, 1.0)
    place(x, punch(0.2, 180.0, 110.0, 0.02, 0.04), 0.0, 0.42)
    place(x, click(0.03, 300.0, 8000.0, 0.003), 0.0, 1.6)
    place(x, click(0.08, 600.0, 2400.0, 0.02), 0.001, 1.4)
    if rng.random() < 0.6:
        place(x, bronze(0.9, rng.uniform(780, 1150), rng.uniform(0.25, 0.5), 0.75), 0.0, 0.45)
    for _ in range(rng.integers(1, 4)):
        place(x, click(0.03, 1500.0, 6000.0, 0.004), rng.uniform(0.04, 0.14), rng.uniform(0.08, 0.2))
    return finish(room(x, 0.3, 0.09), -1.0)


def clang() -> np.ndarray:
    """Bronze striking stone: a bright ping, grit, the knock of the stone."""
    n = n_(1.1)
    x = np.zeros(n)
    place(x, bronze(1.1, rng.uniform(1400, 2100), rng.uniform(0.14, 0.26), 0.9), 0.0, 0.7)
    place(x, click(0.03, 1500.0, 4500.0, 0.008), 0.0, 1.0)
    place(x, crackle(0.1, 3000.0, 3000.0, 9000.0, env(n_(0.1), 0.003, 0.03)), 0.002, 0.5)
    return finish(room(x, 0.35, 0.1), -2.0)


def stab() -> np.ndarray:
    """A knife in the dark, close: a muffled knock of the fist against him,
    the blade sliding in through cloth and flesh, a long wet give."""
    n = n_(0.6)
    x = np.zeros(n)
    place(x, thud(0.14, 280.0, 0.04), 0.0, 1.2)
    place(x, crackle(0.07, 2200.0, 1200.0, 4000.0, env(n_(0.07), 0.003, 0.025)), 0.003, 0.7)
    place(x, squelch(0.45, 250.0, 1100.0, 160.0, 0.16), 0.01, 1.1)
    return finish(lp(room(x, 0.18, 0.04), 3500.0), -2.0)


def fall() -> np.ndarray:
    """A man going down: knees hitting the ground, then the weight of the
    body, the dust and grit thrown up, and his gear clattering after."""
    n = n_(1.3)
    x = np.zeros(n)
    second = rng.uniform(0.12, 0.24)
    place(x, thud(0.2, 420.0, 0.04), 0.0, 0.6)
    place(x, thud(0.35, rng.uniform(170, 230), 0.09), second, 1.4)
    place(x, thud(0.12, 700.0, 0.03), second, 0.6)
    place(x, crackle(0.35, 1800.0, 400.0, 3500.0, env(n_(0.35), 0.004, 0.1)), second, 0.9)
    # The breath driven out of him as he lands.
    place(x, bp(noise(n_(0.3)), 300.0, 1400.0) * env(n_(0.3), 0.01, 0.09), second + 0.01, 0.25)
    for _ in range(rng.integers(3, 7)):
        at = second + rng.uniform(0.02, 0.5) ** 1.4
        if rng.random() < 0.45:
            place(x, bronze(0.3, rng.uniform(1600, 2600), 0.05, 0.7), at, rng.uniform(0.06, 0.16))
        else:
            place(x, modes(0.1, [rng.uniform(380, 450), rng.uniform(900, 1050), rng.uniform(1600, 1900)],
                           [1.0, 0.5, 0.25], [0.025, 0.018, 0.01]), at, rng.uniform(0.12, 0.3))
    return finish(room(x, 0.3, 0.07), -2.0)


def spear_stick() -> np.ndarray:
    """A spear landing point-first: a thunk, then the shaft quivers."""
    n = n_(0.9)
    t = t_(n)
    x = np.zeros(n)
    place(x, punch(0.2, 200.0, 120.0, 0.02, 0.03), 0.0, 0.45)
    place(x, click(0.06, 250.0, 1400.0, 0.025), 0.0, 1.5)
    f = rng.uniform(26.0, 38.0)
    quiver = (np.sin(TAU * f * t) * 0.5 + 0.5) * np.exp(-t / 0.22)
    place(x, bp(noise(n), 250.0, 1200.0) * quiver, 0.01, 1.0)
    place(x, modes(0.6, [rng.uniform(110, 150)], [0.35], [0.18]) * (1.0 + 0.5 * np.sin(TAU * f * t_(n_(0.6)))), 0.0, 1.0)
    return finish(room(x, 0.25, 0.06), -3.0)


def step() -> np.ndarray:
    """A sandalled foot on beaten earth and grit."""
    n = n_(0.22)
    x = np.zeros(n)
    place(x, punch(0.08, rng.uniform(160, 190), rng.uniform(110, 125), 0.012, 0.018), 0.0, 0.38)
    place(x, crackle(0.12, rng.uniform(1500, 3500), 700.0, 5000.0, env(n_(0.12), 0.006, 0.035)), 0.004, 1.6)
    place(x, bp(noise(n_(0.08)), 400.0, 2200.0) * env(n_(0.08), 0.004, 0.02), 0.0, 0.7)
    return finish(x, -3.0)


def parry() -> np.ndarray:
    """A blow turned aside on the shield's bronze rim: a short screech of
    metal sliding on metal, then the ring of both."""
    n = n_(0.9)
    t = t_(n)
    x = np.zeros(n)
    slide = n_(rng.uniform(0.08, 0.13))
    k = np.linspace(0.0, 1.0, slide)
    path = rng.uniform(2600, 3400) + 1400.0 * k + 300.0 * np.sin(TAU * 38.0 * t_(slide))
    scrape = sweep(noise(slide), path, 14.0) * swell(slide, 0.3, 1.5)
    place(x, scrape, 0.0, 1.0)
    place(x, bronze(0.9, rng.uniform(900, 1150), rng.uniform(0.22, 0.38), 0.85), 0.0, 0.5)
    place(x, bronze(0.6, rng.uniform(1800, 2300), 0.12, 0.9), slide / SR, 0.45)
    place(x, click(0.03, 1500.0, 8000.0, 0.004), 0.0, 0.8)
    return finish(room(x, 0.3, 0.09), -1.0)


def gear_step() -> np.ndarray:
    """An armed man's footfall: the step, and his gear answering it: the
    shield on its strap, a spear butt, bronze plates knocking."""
    n = n_(0.4)
    x = np.zeros(n)
    place(x, step(), 0.0, 0.8)
    for _ in range(rng.integers(2, 5)):
        at = rng.uniform(0.01, 0.12)
        if rng.random() < 0.55:
            place(x, bronze(0.25, rng.uniform(1700, 2800), 0.04, 0.7), at, rng.uniform(0.08, 0.18))
        else:
            place(x, modes(0.12, [rng.uniform(300, 420), rng.uniform(800, 1000)], [1.0, 0.5], [0.02, 0.012]), at,
                  rng.uniform(0.15, 0.3))
    place(x, crackle(0.12, 1800.0, 1500.0, 5000.0, env(n_(0.12), 0.01, 0.04)), 0.02, 0.4)
    return finish(x, -3.0)


# --- the scripted moments ------------------------------------------------------------

def pickup() -> np.ndarray:
    n = n_(0.35)
    x = np.zeros(n)
    place(x, modes(0.2, [420.0, 980.0, 1750.0], [1.0, 0.5, 0.25], [0.03, 0.02, 0.012]), 0.0, 0.9)
    place(x, bronze(0.35, 2200.0, 0.08, 0.7), 0.02, 0.25)
    place(x, bp(noise(n_(0.12)), 600.0, 3000.0) * swell(n_(0.12), 0.4), 0.0, 0.25)
    return finish(x, -4.0)


def lyre_note(freq: float, dur: float = 2.2) -> np.ndarray:
    n = n_(dur)
    t = t_(n)
    x = np.zeros(n)
    for k in range(1, 14):
        f = freq * k * (1.0 + 0.0003 * k * k)
        if f > SR * 0.45:
            break
        x += np.sin(TAU * f * t + rng.uniform(0, TAU)) * k ** -1.1 * np.exp(-t * (1.4 + 0.8 * k))
    x += lp(noise(n), 3500.0) * np.exp(-t * 250.0) * 0.4
    return x


def objective() -> np.ndarray:
    n = n_(2.4)
    x = np.zeros(n)
    place(x, lyre_note(329.63), 0.0, 0.8)
    place(x, lyre_note(493.88), 0.2, 0.7)
    return finish(room(x, 0.9, 0.18), -5.0)


def horn_blast(dur: float, base: float) -> np.ndarray:
    """A ram's horn: a breathy, buzzing tone that cracks up into its pitch."""
    n = n_(dur)
    t = t_(n)
    f = base * (1.0 - 0.12 * np.exp(-t / 0.08)) * (1.0 + 0.006 * np.sin(TAU * 4.6 * t))
    ph = np.cumsum(f) / SR
    tone = sum(np.sin(TAU * k * ph) * (k ** -0.9) for k in range(1, 18) if base * k < SR * 0.45)
    tone = peak_eq(tone, 1200.0, 1.5, 2.2)
    breath = bp(noise(n), 800.0, 3000.0) * 0.08
    e = np.clip(t / 0.07, 0, 1) * np.clip((dur - t) / 0.25, 0, 1)
    return (lp(tone, 4500.0) + breath) * e


def horn() -> np.ndarray:
    x = horn_blast(2.4, rng.uniform(158.0, 168.0))
    return finish(room(x, 1.6, 0.35, 4000.0), -2.0)


def alarm() -> np.ndarray:
    n = n_(1.8)
    x = np.zeros(n)
    place(x, horn_blast(0.5, 262.0), 0.0, 1.0)
    place(x, horn_blast(0.6, 262.0), 0.72, 1.0)
    return finish(room(x, 1.2, 0.3, 4000.0), -2.0)


def creak(dur: float, f0: float, f1: float, rough: float = 0.5) -> np.ndarray:
    """Timber grinding on timber: stick-slip pulses at a wandering rate."""
    n = n_(dur)
    t = t_(n)
    k = np.linspace(0.0, 1.0, n)
    rate = (f0 + (f1 - f0) * k) * (1.0 + 0.25 * np.sin(TAU * 1.7 * t) + 0.1 * np.sin(TAU * 6.3 * t))
    ph = np.cumsum(rate) / SR
    pulses = np.maximum(0.0, np.sin(TAU * ph)) ** 12 * (1.0 + rough * noise(n))
    body = bp(pulses, 180.0, 2400.0)
    body = peak_eq(peak_eq(body, 420.0, 4.0, 3.0), 1150.0, 5.0, 2.0)
    return body * np.clip(t / 0.15, 0, 1) * np.clip((dur - t) / 0.2, 0, 1)


def heavy_thud(dur: float = 0.6) -> np.ndarray:
    n = n_(dur)
    x = np.zeros(n)
    place(x, punch(dur, 120.0, 55.0, 0.04, 0.12, 2.0), 0.0, 0.7)
    place(x, modes(dur, [150.0, 330.0, 560.0, 910.0], [0.8, 0.55, 0.35, 0.2], [0.1, 0.07, 0.05, 0.03]), 0.0, 1.0)
    place(x, click(0.06, 300.0, 2500.0, 0.014), 0.0, 1.0)
    return x


def bar() -> np.ndarray:
    n = n_(1.8)
    x = np.zeros(n)
    place(x, creak(1.0, 18.0, 30.0), 0.0, 0.5)
    place(x, heavy_thud(0.7), 1.05, 1.0)
    return finish(room(x, 0.6, 0.15), -2.0)


def gate() -> np.ndarray:
    n = n_(3.6)
    x = np.zeros(n)
    place(x, creak(3.1, 9.0, 14.0, 0.8) * 1.0, 0.0, 0.7)
    place(x, lp(creak(3.1, 4.0, 6.0, 1.0), 400.0), 0.0, 0.9)
    place(x, heavy_thud(0.7), 2.95, 1.0)
    return finish(room(x, 1.0, 0.2), -2.0)


def cloth() -> np.ndarray:
    """A hand taking hold of wool: a short rub, and the weave giving."""
    dur = rng.uniform(0.26, 0.36)
    n = n_(dur)
    x = bp(noise(n), 500.0, 3800.0) * swell(n, rng.uniform(0.2, 0.35), 1.6)
    x += crackle(dur, 700.0, 900.0, 4200.0, swell(n, 0.3)) * 0.5
    place(x, lp(noise(n_(0.1)), 380.0) * swell(n_(0.1), 0.2), 0.02, 0.9)
    return finish(x, -7.0)


def wood() -> np.ndarray:
    """Timber shifted on timber: a short groan and a knock as it seats."""
    n = n_(0.8)
    x = np.zeros(n)
    place(x, creak(0.45, 26.0, 40.0, 0.7), 0.0, 0.55)
    place(x, modes(0.3, [240.0, 510.0, 880.0], [1.0, 0.5, 0.25], [0.05, 0.035, 0.02]), 0.4, 0.8)
    place(x, click(0.04, 500.0, 3000.0, 0.007), 0.4, 0.6)
    return finish(room(x, 0.35, 0.1), -4.0)


def peg() -> np.ndarray:
    """A wooden peg driven into its hole with a mallet: a short, dry tock,
    the timbers under it answering."""
    dur = 0.42
    x = np.zeros(n_(dur))
    f = rng.uniform(0.92, 1.1)
    place(x, modes(0.3, [310.0 * f, 690.0 * f, 1180.0 * f, 1900.0 * f], [1.0, 0.7, 0.4, 0.2], [0.05, 0.03, 0.018, 0.01]), 0.0, 1.0)
    place(x, modes(0.4, [96.0, 171.0], [0.8, 0.5], [0.09, 0.06]), 0.0, 0.7)
    place(x, click(0.03, 700.0, 4200.0, 0.005), 0.0, 0.7)
    return finish(room(x, 0.25, 0.08), -3.0)


def leaves() -> np.ndarray:
    """An armful of dry leaves swept together."""
    dur = rng.uniform(0.7, 0.95)
    n = n_(dur)
    shape = swell(n, rng.uniform(0.3, 0.5), 1.5)
    x = crackle(dur, 900.0, 1800.0, 8200.0, shape) + 0.35 * bp(noise(n), 1500.0, 7000.0) * shape
    x += 0.5 * crackle(dur, 130.0, 900.0, 5200.0, shape)
    return finish(x, -8.0)


def crack() -> np.ndarray:
    """Green wood bent until it breaks."""
    x = np.zeros(n_(0.6))
    place(x, creak(0.3, 30.0, 70.0, 0.9), 0.0, 0.35)
    for at, g in ((0.26, 0.6), (0.3, 1.0), (0.335, 0.5)):
        place(x, click(0.05, 900.0, 7000.0, 0.006), at, g)
        place(x, modes(0.12, [520.0, 1240.0, 2300.0], [1.0, 0.6, 0.4], [0.02, 0.012, 0.008]), at, g * 0.8)
    return finish(room(x, 0.2, 0.06), -4.0)


def timber() -> np.ndarray:
    """A tall tree going over: the hinge tearing, the rush of the crown
    through the air, and the ground struck."""
    n = n_(4.2)
    x = np.zeros(n)
    place(x, creak(1.5, 10.0, 34.0, 0.9), 0.0, 0.7)
    for at in (0.9, 1.15, 1.32, 1.42, 1.5):
        place(x, click(0.06, 500.0, 5200.0, 0.01), at, rng.uniform(0.5, 1.0))
        place(x, modes(0.2, [260.0, 610.0, 1130.0], [1.0, 0.5, 0.3], [0.04, 0.025, 0.015]), at, 0.6)
    air = n_(1.5)
    place(x, bp(noise(air), 700.0, 5200.0) * np.linspace(0.0, 1.0, air) ** 2.2, 1.3, 0.8)
    place(x, heavy_thud(0.9), 2.75, 1.5)
    place(x, lp(noise(n_(0.9)), 260.0, 3) * env(n_(0.9), 0.01, 0.22), 2.75, 2.2)
    place(x, crackle(1.2, 900.0, 1500.0, 7800.0, env(n_(1.2), 0.02, 0.35)), 2.75, 0.9)
    return finish(room(x, 0.9, 0.16), -1.5)


def great_wave() -> np.ndarray:
    """A wall of water coming down: the long rising roar before it, the
    fall, and the hiss of it running away."""
    dur = 6.0
    n = n_(dur)
    k = np.linspace(0.0, dur, n)
    rise = np.clip(k / 2.6, 0, 1) ** 2.2 * np.exp(-np.maximum(k - 2.7, 0.0) / 0.9)
    x = lp(noise(n), 190.0, 3) * rise * 2.4 + bp(noise(n), 200.0, 1500.0) * rise ** 1.5 * 0.9
    place(x, lp(noise(n_(1.6)), 420.0, 2) * env(n_(1.6), 0.03, 0.45), 2.6, 1.9)
    place(x, punch(0.9, 88.0, 34.0, 0.09, 0.3, 2.0), 2.62, 1.1)
    hiss = n_(3.2)
    place(x, hp(lp(noise(hiss), 7000.0), 1300.0) * swell(hiss, 0.18, 1.6), 2.7, 0.6)
    return finish(room(x, 1.1, 0.18), -1.0, 0.3)


def sheathe() -> np.ndarray:
    """A sword run home: bronze whispering down leather and wood, and the
    guard knocking on the mouth of the sheath."""
    n = n_(0.8)
    x = np.zeros(n)
    slide = n_(rng.uniform(0.3, 0.38))
    k = np.linspace(0.0, 1.0, slide)
    place(x, sweep(noise(slide), 3600.0 - 1500.0 * k, 5.0) * swell(slide, 0.7, 1.3), 0.0, 0.7)
    place(x, bp(noise(slide), 300.0, 1400.0) * swell(slide, 0.6), 0.0, 0.4)
    place(x, modes(0.2, [310.0, 760.0, 1300.0], [1.0, 0.5, 0.3], [0.03, 0.02, 0.012]), slide / SR, 0.9)
    place(x, bronze(0.4, rng.uniform(1500, 1900), 0.07, 0.8), slide / SR, 0.3)
    return finish(x, -5.0)


def knock() -> np.ndarray:
    """Knuckles on the hollow flank of the horse."""
    n = n_(1.3)
    x = np.zeros(n)
    for k in range(3):
        at = k * 0.36 + rng.uniform(-0.02, 0.02)
        place(x, modes(0.3, [170.0, 395.0, 660.0, 1010.0], [1.0, 0.55, 0.3, 0.15], [0.05, 0.035, 0.025, 0.015]), at, 1.0)
        place(x, click(0.03, 800.0, 4000.0, 0.004), at, 0.4)
    return finish(room(x, 0.7, 0.25, 2500.0), -2.0)


def hatch() -> np.ndarray:
    n = n_(1.3)
    x = np.zeros(n)
    place(x, creak(0.7, 14.0, 22.0, 0.6), 0.0, 0.6)
    place(x, heavy_thud(0.5), 0.75, 0.7)
    return finish(room(x, 0.5, 0.15), -3.0)


def fire_burst() -> np.ndarray:
    n = n_(1.6)
    x = np.zeros(n)
    roar = lp(noise(n), 700.0) * swell(n, 0.25, 1.5)
    place(x, roar, 0.0, 1.0)
    place(x, crackle(1.6, 60.0, 1500.0, 9000.0, swell(n, 0.3, 1.2)), 0.0, 2.5)
    return finish(x, -3.0)


def thunder() -> np.ndarray:
    n = n_(5.5)
    t = t_(n)
    x = np.zeros(n)
    place(x, hp(noise(n_(0.25)), 1500.0) * env(n_(0.25), 0.002, 0.05), 0.0, 0.8)
    rumble = lp(noise(n), 160.0, 4) * (np.exp(-t / 1.6) * np.clip(t / 0.15, 0, 1))
    rumble *= np.clip(1.0 + 0.6 * drift(n, 3.0), 0.1, 3.0)
    place(x, rumble, 0.03, 3.0)
    place(x, lp(noise(n), 90.0, 4) * np.exp(-np.maximum(t - 0.8, 0) / 1.4) * np.clip((t - 0.6) / 0.6, 0, 1), 0.0, 3.0)
    return finish(room(x, 2.0, 0.3, 1500.0), -1.0)


def helmet() -> np.ndarray:
    n = n_(0.8)
    x = np.zeros(n)
    place(x, bronze(0.8, 1150.0, 0.2, 0.8), 0.0, 0.6)
    place(x, thump(0.2, 120.0, 70.0, 0.02, 0.04), 0.0, 0.6)
    place(x, crackle(0.08, 2000.0, 1000.0, 4000.0, env(n_(0.08), 0.002, 0.03)), 0.0, 0.4)
    return finish(room(x, 0.3, 0.08), -4.0)


def splash() -> np.ndarray:
    """A boulder the size of a hill going into the sea: the slap, the
    plume of spray falling back, the swell rolling away."""
    n = n_(3.2)
    t = t_(n)
    x = np.zeros(n)
    place(x, thump(0.7, 90.0, 35.0, 0.05, 0.25), 0.0, 1.2)
    place(x, hp(noise(n_(0.12)), 600.0) * env(n_(0.12), 0.002, 0.04), 0.0, 0.7)
    spray = bp(noise(n), 900.0, 7000.0) * np.clip(t / 0.25, 0, 1) * np.exp(-np.maximum(t - 0.35, 0) / 0.6)
    place(x, spray, 0.08, 0.6)
    place(x, crackle(2.4, 160.0, 1500.0, 8000.0, env(n_(2.4), 0.3, 0.8)), 0.4, 1.2)
    place(x, lp(noise(n), 220.0, 3) * np.exp(-t / 1.2), 0.0, 1.6)
    return finish(room(x, 1.2, 0.2, 3000.0), -2.0)


def wade() -> np.ndarray:
    """A leg pushed through knee-deep water: the shove, the slop round the
    shin, and drops falling back off the greave."""
    n = n_(0.6)
    t = t_(n)
    x = np.zeros(n)
    at = rng.uniform(0.1, 0.15)
    push = bp(noise(n), 260.0, rng.uniform(1400.0, 1900.0)) * np.exp(-((t - at) / 0.07) ** 2)
    x += push
    place(x, wet(0.2, rng.uniform(420.0, 620.0), 180.0, 0.05), at, 0.45)
    # Bubbles closing behind it: short falling tones.
    for _ in range(int(rng.integers(3, 6))):
        m = n_(rng.uniform(0.02, 0.05))
        tt = t_(m)
        f = rng.uniform(420.0, 980.0)
        place(x, np.sin(TAU * (f * tt + 4.0 * f * tt**2)) * np.sin(np.pi * tt / tt[-1]) ** 2, at + rng.uniform(0.03, 0.25),
              rng.uniform(0.1, 0.25))
    place(x, crackle(0.35, 70.0, 1800.0, 7000.0, env(n_(0.35), 0.03, 0.12)), at + 0.06, 0.5)
    return finish(room(x, 0.25, 0.06), -7.0)


def flood() -> np.ndarray:
    """The Scamander rearing up: a wave heard far up the river bed, coming on,
    breaking over a man, and dragging away down the stones."""
    n = n_(6.0)
    t = t_(n)
    peak = 3.1
    near = np.where(t < peak, np.exp((t - peak) / 0.85), np.exp(-(t - peak) / 0.9))
    x = lp(noise(n), 160.0, 3) * near * 3.0
    x += bp(noise(n), 200.0, 1400.0) * near ** 1.3 * 0.9
    x += bp(noise(n), 1200.0, 7500.0) * near ** 2.4 * 0.8
    place(x, thump(0.8, 70.0, 32.0, 0.05, 0.3), peak - 0.05, 1.4)
    place(x, crackle(2.6, 150.0, 1200.0, 7000.0, env(n_(2.6), 0.1, 0.8)), peak, 1.0)
    # Stones knocked along the bed.
    for _ in range(26):
        place(x, click(0.03, 500.0, 2600.0, 0.006), peak + rng.normal(0.2, 0.8), rng.uniform(0.1, 0.35))
    x[-n_(0.4):] *= np.linspace(1.0, 0.0, n_(0.4))
    return finish(room(x, 1.0, 0.18, 3000.0), -1.5)


def roar(i: int) -> np.ndarray:
    """Polyphemus bellowing: a man's cry dropped an octave and more, as from
    a chest the size of a cart, ringing in the rock."""
    voice, ph = [("am_onyx", "ˈɑːːːɡhh…"), ("am_fenrir", "ˈɔːːːhh…"), ("bm_george", "ˈaɪːːːː…")][i % 3]
    x = speak(voice, phonemes=ph, speed=0.7)
    x = bend(x, rng.uniform(0.6, 0.66), rng.uniform(0.44, 0.5))
    x *= np.linspace(1.0, 0.45, x.size) ** 0.6
    x = strain(x, 3.4, 1.2)
    x = lp(x, 2600.0) + lp(x, 180.0, 2) * 1.5
    return finish(room(x, 2.2, 0.35, 1800.0), -1.0)


def chop() -> np.ndarray:
    """A bronze blade biting into green olive wood: the knock of the blow,
    the wood's own short ring, and a splinter of crackle."""
    n = n_(0.7)
    x = np.zeros(n)
    place(x, thump(0.25, rng.uniform(180.0, 230.0), 110.0, 0.012, 0.05), 0.0, 1.0)
    place(x, modes(0.5, [rng.uniform(420, 520), rng.uniform(900, 1100), rng.uniform(1600, 1900)], [1.0, 0.5, 0.25],
                   [0.06, 0.04, 0.025]), 0.0, 0.35)
    place(x, crackle(0.12, 900.0, 1500.0, 7000.0, env(n_(0.12), 0.001, 0.03)), 0.005, 0.8)
    place(x, bronze(0.4, rng.uniform(2400, 2700), 0.06, 0.6), 0.0, 0.08)
    return finish(room(x, 0.6, 0.18, 3000.0), -2.0)


def sizzle() -> np.ndarray:
    """Hot wood in the embers: a hiss that rises and falls, popping."""
    n = n_(1.1)
    t = t_(n)
    hiss = bp(noise(n), 2500.0, 9000.0) * np.sin(np.pi * t / 1.1) ** 0.8 * (0.7 + 0.3 * np.sin(TAU * 7.0 * t))
    x = hiss * 0.5 + crackle(1.1, 40.0, 1200.0, 8000.0, np.sin(np.pi * t / 1.1)) * 1.4
    return finish(room(x, 0.5, 0.15, 3500.0), -6.0)


def hiss() -> np.ndarray:
    """The stake in the eye: 'as when a smith dips a great axe in cold water
    and it hisses loud': a burst of steam and seething, dying away."""
    n = n_(2.6)
    t = t_(n)
    steam = bp(noise(n), 1800.0, 11000.0) * np.exp(-t / 0.9) * np.clip(t / 0.04, 0, 1)
    seethe = crackle(2.6, 260.0, 900.0, 6000.0, np.exp(-t / 0.7)) * 1.5
    x = steam + seethe + lp(noise(n), 400.0) * np.exp(-t / 0.5) * 0.6
    return finish(room(x, 1.6, 0.3, 2500.0), -1.0)


def knead() -> np.ndarray:
    """Wax worked soft between the palms: a damp squeeze and a little smack."""
    n = n_(0.35)
    t = t_(n)
    squish = bp(noise(n), 300.0, 2400.0) * np.sin(np.pi * np.clip(t / 0.28, 0, 1)) ** 2
    place(squish, lp(noise(n_(0.03)), 3000.0) * env(n_(0.03), 0.001, 0.008), rng.uniform(0.18, 0.25), 0.8)
    return finish(room(squish, 0.2, 0.05), -10.0)


def rope() -> np.ndarray:
    """A hemp rope hauled tight: fibres rasping on fibres, the creak of the knot."""
    n = n_(0.8)
    x = np.zeros(n)
    rasp = bp(noise(n_(0.5)), 600.0, 4000.0) * env(n_(0.5), 0.05, 0.2)
    rasp *= 1.0 + 0.8 * np.sin(TAU * rng.uniform(28.0, 40.0) * t_(n_(0.5)))
    place(x, rasp, 0.0, 0.6)
    place(x, creak(0.45, rng.uniform(140.0, 200.0), rng.uniform(90.0, 130.0), 0.6), 0.2, 0.8)
    return finish(room(x, 0.4, 0.1), -4.0)


def bow_draw() -> np.ndarray:
    """A horn-and-sinew bow drawn: the stave groaning as it bends, the string
    stretching taut under the fingers."""
    d = rng.uniform(0.6, 0.75)
    n = n_(d)
    x = np.zeros(n)
    place(x, creak(d * 0.9, rng.uniform(60.0, 80.0), rng.uniform(150.0, 190.0), 0.35), 0.0, 0.7)
    stretch = bp(noise(n), 1800.0, 5200.0) * swell(n, 0.75, 2.5) * 0.25
    return finish(room(x + stretch, 0.3, 0.08), -9.0)


def bow_loose() -> np.ndarray:
    """The string let go: a low twang off the stave and the hiss of the
    arrow leaving."""
    n = n_(0.7)
    t = t_(n)
    f0 = rng.uniform(95.0, 115.0)
    twang = (np.sin(TAU * f0 * t) + 0.45 * np.sin(TAU * 2.02 * f0 * t) + 0.2 * np.sin(TAU * 3.1 * f0 * t))
    twang *= np.exp(-t / 0.09) * (1.0 + 0.3 * np.sin(TAU * 19.0 * t))
    snap = click(0.03, 900.0, 6000.0, 0.006)
    hiss = sweep(noise(n), 3600.0 * (1.0 - np.linspace(0.0, 1.0, n)) ** 1.6 + 700.0, 3.0) * swell(n, 0.12, 2.0) * 0.5
    x = np.zeros(n)
    place(x, twang, 0.0, 0.8)
    place(x, snap, 0.0, 0.6)
    place(x, hiss, 0.01, 0.7)
    return finish(room(x, 0.25, 0.1), -3.0)


def bow_sing() -> np.ndarray:
    """The string of the great bow tried with a finger: it sings under his hand
    like the voice of a swallow (Odyssey 21.411), and dies away on the stave."""
    n = n_(1.9)
    t = t_(n)
    x = np.zeros(n)
    # Plucked sharp and settling: a taut cord starts a little above its note.
    f0 = 392.0 * (1.0 + 0.012 * np.exp(-t / 0.07))
    ph = TAU * np.cumsum(f0) / SR
    for k in range(1, 12):
        # (Plucked near the middle, so the even partials are faint.)
        amp = (1.0 if k % 2 else 0.3) / k ** 1.15
        x += amp * np.sin(ph * k * np.sqrt(1.0 + 0.00035 * k * k) + 0.3 * k) * np.exp(-t * (1.9 + 0.75 * k))
    x *= 1.0 + 0.10 * np.sin(TAU * 5.6 * t) * np.exp(-t / 0.8)
    body = np.sin(TAU * 98.0 * t) * np.exp(-t / 0.16) * 0.35
    place(x, click(0.02, 1400.0, 7000.0, 0.004), 0.0, 0.35)
    return finish(room(x + body, 0.9, 0.22), -6.0)


def pour() -> np.ndarray:
    """Dark wine poured into the wooden bowl: a gurgle filling up."""
    n = n_(2.0)
    t = t_(n)
    x = np.zeros(n)
    fill = np.clip(t / 2.0, 0.0, 1.0)
    at = 0.0
    while at < 1.9:
        m = n_(rng.uniform(0.03, 0.07))
        tt = t_(m)
        f = rng.uniform(500.0, 900.0) * (1.0 + 0.8 * fill[min(n_(at), n - 1)])
        blob = np.sin(TAU * np.cumsum(f * (1.0 + 2.0 * tt / tt[-1])) / SR) * np.sin(np.pi * tt / tt[-1])
        place(x, blob, at, rng.uniform(0.2, 0.5))
        at += rng.uniform(0.02, 0.06)
    x += bp(noise(n), 800.0, 5000.0) * 0.08 * np.sin(np.pi * t / 2.0)
    return finish(room(x, 0.3, 0.1), -8.0)


def gulp(i: int = 0) -> np.ndarray:
    """A giant swallowing: a deep wet knock in a huge throat."""
    n = n_(0.9)
    x = np.zeros(n)
    for k in range(2):
        place(x, thump(0.3, rng.uniform(90.0, 120.0), 45.0, 0.04, 0.09), k * 0.32, 1.0)
        place(x, wet(0.25, 700.0, 200.0, 0.06), k * 0.32 + 0.02, 0.5)
    return finish(room(lp(x, 1800.0), 1.2, 0.3, 1500.0), -3.0)


# --- voices ------------------------------------------------------------------------

def kokoro():
    global _kokoro
    if _kokoro is None:
        from kokoro_onnx import Kokoro
        _kokoro = Kokoro(str(_model_dir / "kokoro-v1.0.onnx"), str(_model_dir / "voices-v1.0.bin"))
    return _kokoro


def speak(voice: str, text: str = "", phonemes: str = "", speed: float = 1.0) -> np.ndarray:
    if phonemes:
        s, rate = kokoro().create(phonemes, voice=voice, speed=speed, is_phonemes=True)
    else:
        s, rate = kokoro().create(text, voice=voice, speed=speed, lang="en-gb")
    x = np.asarray(s, dtype=np.float64)
    loud = np.flatnonzero(np.abs(x) > 0.015)
    if loud.size:
        x = x[max(loud[0] - 200, 0): loud[-1] + 400]
    return signal.resample_poly(x, 147, 80)  # 24 kHz -> 44.1 kHz


def bend(x: np.ndarray, start: float, end: float) -> np.ndarray:
    """Plays a sound with its pitch (and pace) sliding from [start] to [end]."""
    rate = np.linspace(start, end, x.size)
    pos = np.cumsum(rate)
    pos = pos[pos < x.size - 1]
    # Read faster than it was written and its top would fold back down: cut it first.
    return np.interp(pos, np.arange(x.size), lp(x, SR * 0.45 / max(1.0, start, end)))


def strain(x: np.ndarray, drive: float = 2.6, presence: float = 1.6) -> np.ndarray:
    """A voice forced out of a body in pain or fury: driven into distortion,
    stripped of its boom, its bite brought forward."""
    x = x / max(np.abs(x).max(), 1e-9)
    x = np.tanh(drive * x) / np.tanh(drive)
    x = hp(x, 110.0)
    return peak_eq(x, 2600.0, 1.2, presence)


# Voices for the battlefield. bm_lewis is left out: given a bare cry it
# whispers. Each cry below is a voice and spelling that measured at least 80%
# voiced: some pairs come out as breath rather than a voice.
MEN = ["am_onyx", "am_fenrir", "am_eric", "am_liam", "am_michael", "am_adam", "bm_george", "bm_daniel", "am_puck"]
GRUNTS = [("am_fenrir", "hˈʌ!"), ("am_eric", "hˈɐːk!"), ("am_adam", "ˈʌɡ!"), ("bm_george", "ˈɐːh!"),
          ("am_liam", "hˈɐːk!"), ("am_michael", "ˈɐːh!"), ("am_puck", "hˈʌ!"), ("bm_fable", "hˈʌŋ!")]
HURTS = [("bm_george", "ˈɐːh!"), ("bm_george", "hˈʌ!"), ("am_onyx", "hˈʌ!"), ("bm_george", "ˈʌɡ!"), ("am_onyx", "ˈaɪ!")]
DEATHS = [("am_eric", "ˈɑːɡhh…"), ("am_liam", "ˈaɪːːː…"), ("bm_george", "ˈɔːːhh…"), ("bm_daniel", "ˈʌːːɡ…"),
          ("am_michael", "ˈɔːːhh…"), ("am_fenrir", "ˈaɪːːː…"), ("am_onyx", "ˈaɪːːː…"), ("am_puck", "ˈaɪːːː…")]


def gasp(dur: float, rise: bool = True) -> np.ndarray:
    """Air dragged in through the mouth (or driven out): breath noise through
    a moving mouth-shape, swelling and gone."""
    n = n_(dur)
    k = np.linspace(0.0, 1.0, n)
    path = (700.0 + 1500.0 * k) if rise else (1700.0 - 1100.0 * k)
    x = sweep(noise(n), path, 2.2) + 0.4 * bp(noise(n), 2500.0, 6000.0)
    return x * swell(n, 0.35 if rise else 0.15, 2.0)


def fry(x: np.ndarray, start: float, depth: float) -> np.ndarray:
    """A voice breaking into creak as its strength goes: from [start] (share
    of its length) on, it stutters at an uneven 25-45 pulses a second."""
    n = x.size
    t = t_(n)
    rate = 32.0 + 10.0 * drift(n, 3.0)
    # Soft-edged pulses: a creak, not a row of clicks.
    pulses = 0.5 + 0.5 * np.tanh(3.0 * np.sin(TAU * np.cumsum(rate) / SR))
    k = np.clip((np.linspace(0.0, 1.0, n) - start) / max(1.0 - start, 1e-3), 0.0, 1.0)
    return x * (1.0 - depth * k + depth * k * pulses)


def rattle(dur: float, decay: float) -> np.ndarray:
    """The last breath going out through blood in the throat: a breathy
    exhale with slow, low bubbles in it."""
    n = n_(dur)
    x = gasp(dur, rise=False) * 0.6
    x += squelch(dur, 140.0, 520.0, 28.0, decay) * 1.6
    return lp(x, 2600.0) * env(n, 0.02, decay)


def grunt(i: int) -> np.ndarray:
    """A soldier hit but standing: a short cry forced out of him with the air."""
    voice, ph = GRUNTS[i % len(GRUNTS)]
    x = speak(voice, phonemes=ph)
    x = bend(x, rng.uniform(1.0, 1.1), rng.uniform(0.86, 0.95))
    x = strain(x, 2.0, 1.4)
    out = np.zeros(x.size + n_(0.3))
    place(out, gasp(0.12, rise=False) * 0.5, 0.0)
    place(out, x, 0.03)
    place(out, gasp(0.22, rise=True) * 0.25, x.size / SR + 0.02)
    return finish(room(lp(out, 5500.0), 0.25, 0.08), -1.0)


def hurt(i: int) -> np.ndarray:
    """The hero hit: one deep voice, close."""
    voice, ph = HURTS[i % len(HURTS)]
    x = speak(voice, phonemes=ph)
    x = bend(x, 0.96, 0.84)
    return finish(room(strain(x, 2.8), 0.2, 0.05), -1.0)


# How a man dies, by variant: a gasp before the cry, the cry broken off by a
# catch in the throat, the voice failing into creak, and the breath after.
DYING = [
    {"gasp": True, "choke": False, "second": False, "rattle": 0.7},
    {"gasp": False, "choke": True, "second": False, "rattle": 0.9},
    {"gasp": True, "choke": True, "second": True, "rattle": 0.6},
    {"gasp": False, "choke": False, "second": True, "rattle": 1.0},
]


def death(i: int) -> np.ndarray:
    """A man's death: he catches his breath, the cry comes out of him and
    breaks, the voice fails into a creak, and the last breath goes out
    through blood. Less a scream than the sound of a body giving up."""
    voice, ph = DEATHS[i % len(DEATHS)]
    how = DYING[i % len(DYING)]
    cry = speak(voice, phonemes=ph, speed=0.78)
    cry = bend(cry, rng.uniform(1.0, 1.08), rng.uniform(0.62, 0.74))
    cry = fry(cry, rng.uniform(0.35, 0.55), 0.85)
    cry *= np.linspace(1.0, 0.3, cry.size) ** 0.9
    cry = strain(cry, 1.6, 1.3)
    out = np.zeros(cry.size * 2 + n_(1.4))
    at = 0.0
    if how["gasp"]:
        place(out, gasp(rng.uniform(0.18, 0.28)), 0.0, 0.22)
        at = 0.2
    if how["choke"]:
        # A catch in the throat: the cry stops dead, then a weaker remnant.
        cut = int(cry.size * rng.uniform(0.38, 0.55))
        head = cry[:cut].copy()
        head[-n_(0.006):] *= np.linspace(1.0, 0.0, n_(0.006))
        place(out, head, at)
        at += cut / SR + rng.uniform(0.07, 0.12)
        tail = bend(cry[cut:], 0.94, 0.85) * 0.45
        place(out, tail, at)
        at += tail.size / SR
    else:
        place(out, cry, at)
        at += cry.size / SR
    if how["second"]:
        # Once more, weaker and lower, as he tries to draw breath.
        again = bend(cry[: cry.size // 2], 0.82, 0.7) * 0.3
        place(out, gasp(0.15) * 0.3, at + 0.05)
        place(out, again, at + 0.2)
        at += 0.2 + again.size / SR
    place(out, rattle(rng.uniform(0.5, 0.8), 0.35), at - 0.05, how["rattle"] * 0.55)
    return finish(room(lp(out, 4500.0), 0.3, 0.09), -1.0)


EFFORTS = [("am_fenrir", "hˈæ!"), ("am_eric", "hˈɑː!"), ("bm_george", "hˈʌp!"), ("am_liam", "hjˈæ!"),
           ("am_michael", "hˈɐː!"), ("am_adam", "hˈʌ!"), ("bm_daniel", "hˈæ!"), ("am_onyx", "hˈɑː!")]


def effort(i: int) -> np.ndarray:
    """The breath a man drives out as he puts his weight behind a blow."""
    voice, ph = EFFORTS[i % len(EFFORTS)]
    x = speak(voice, phonemes=ph, speed=1.25)
    x = bend(x, rng.uniform(1.0, 1.08), rng.uniform(0.9, 0.98))
    # Short: the end of a shout is not part of a swing.
    x = x[: n_(0.32)]
    x[-n_(0.04):] *= np.linspace(1.0, 0.0, n_(0.04))
    return finish(room(strain(x, 3.0, 1.8), 0.2, 0.06), -1.0)


def shout(i: int) -> np.ndarray:
    """A Trojan watchman who has seen something in the dark."""
    words = ["Achaeans!", "To arms!", "Who goes there?", "Halt!", "Wake up! Wake up!", "Achaeans in the city!"][i % 6]
    x = speak(MEN[(i * 3 + 2) % len(MEN)], text=words, speed=1.12)
    x = bend(x, 1.04, 0.98)
    return finish(room(strain(x, 2.0, 2.0), 0.6, 0.18, 4000.0), -1.0)


# --- the dead ----------------------------------------------------------------------

def ghost_breath(dur: float) -> np.ndarray:
    """Breath through a mouth that shapes no word: two moving formants on air."""
    n = n_(dur)
    k = np.linspace(0.0, 1.0, n)
    f1 = 420.0 + 260.0 * np.sin(TAU * (k * rng.uniform(0.6, 1.4) + rng.uniform(0, 1)))
    f2 = 1350.0 + 650.0 * np.sin(TAU * (k * rng.uniform(0.5, 1.2) + rng.uniform(0, 1)))
    x = sweep(noise(n), f1, 7.0) + 0.7 * sweep(noise(n), f2, 9.0) + 0.05 * hp(noise(n), 5000.0)
    return x * swell(n, rng.uniform(0.3, 0.6), 2.0)


def shade_breath() -> np.ndarray:
    """One of the dead setting out: a drawn, cold breath, close at hand."""
    x = ghost_breath(rng.uniform(1.0, 1.4))
    x += 0.35 * bp(noise(x.size), 180.0, 420.0) * swell(x.size, 0.4, 2.0)
    return finish(room(x, 0.9, 0.35, 2600.0), -2.0)


CRIES = [("bf_emma", "ˈiːːː…"), ("bm_george", "ˈɔːːː…"), ("af_bella", "ˈiːːː…"), ("am_onyx", "ˈuːːː…"), ("bf_isabella", "ˈuːːː…")]


def shade_cry(i: int) -> np.ndarray:
    """"Squeaking like bats": a thin cry, more air than voice, falling away
    as he goes to mist."""
    voice, ph = CRIES[i % len(CRIES)]
    v = speak(voice, phonemes=ph, speed=0.62)
    v = v / max(np.abs(v).max(), 1e-9)
    up = 1.55 if voice[1] == "f" else 2.1
    v = bend(v, up, up * 0.62)
    n = max(v.size, n_(1.1))
    body = pad(v, n)
    # The voice only opens and shuts the breath; little of it is left bare.
    shape = lp(np.abs(body), 14.0)
    shape /= max(shape.max(), 1e-9)
    air = bp(noise(n), 900.0, 4200.0) * shape * 1.6
    x = 0.34 * hp(body, 500.0) + air + 0.12 * np.interp(np.arange(n), np.arange(n), np.roll(hp(body, 500.0), n_(0.017)))
    x *= np.linspace(1.0, 0.0, n) ** 0.8
    out = np.zeros(n + n_(0.9))
    place(out, x, 0.0)
    return finish(hall_mono(out, 1.6, 0.45), -2.0)


def hall_mono(x: np.ndarray, seconds: float, wet: float) -> np.ndarray:
    return hall(np.stack([x, x], axis=1), seconds, wet, 3200.0).mean(axis=1)


def thousands() -> np.ndarray:
    """All of them at once, with "an inhuman cry": forty voices rising."""
    dur = 6.0
    out = np.zeros(n_(dur + 1.5))
    for k in range(34):
        c = shade_cry(int(rng.integers(0, len(CRIES))))
        c = bend(c, rng.uniform(0.75, 1.15), rng.uniform(0.6, 0.95))
        at = dur * rng.uniform(0.0, 0.72) ** 0.8
        place(out, c, at, 0.10 + 0.30 * at / dur)
    n = out.size
    out += bp(noise(n), 200.0, 900.0) * swell(n, 0.7, 2.0) * 0.5
    return finish(hall_mono(out, 2.8, 0.45), -1.0)


def dig() -> np.ndarray:
    """A blade driven into turf, and the clod levered out."""
    x = np.zeros(n_(0.85))
    place(x, thud(0.22, 420.0, 0.05), 0.0, 1.0)
    place(x, crackle(0.16, 260.0, 900.0, 5200.0) * env(n_(0.16), 0.004, 0.05), 0.0, 0.7)
    tear = crackle(0.34, 420.0, 500.0, 3600.0) * swell(n_(0.34), 0.45, 2.0)
    place(x, tear, 0.26, 0.55)
    for _ in range(5):
        place(x, thud(0.07, rng.uniform(500.0, 900.0), 0.018), rng.uniform(0.5, 0.75), rng.uniform(0.08, 0.2))
    return finish(room(x, 0.2, 0.05), -2.0)


def sow() -> np.ndarray:
    """A handful of barley falling on turned earth."""
    x = np.zeros(n_(0.6))
    for _ in range(60):
        n = n_(0.012)
        tick = bp(noise(n), 1800.0, 7000.0) * env(n, 0.0006, 0.003)
        place(x, tick, 0.12 + 0.36 * rng.beta(2.0, 3.0), rng.uniform(0.15, 0.6))
    return finish(x, -7.0)


def bleat(i: int) -> np.ndarray:
    """A ram, and a ewe."""
    dur = [0.95, 0.7][i % 2]
    base = [210.0, 330.0][i % 2]
    m = n_(dur)
    tt = t_(m)
    f = base * (1.0 + 0.05 * np.sin(TAU * 6.5 * tt) - 0.12 * tt / dur)
    x = signal.sawtooth(TAU * np.cumsum(f) / SR) * (0.5 + 0.5 * np.sin(TAU * 12.0 * tt)) * np.sin(np.pi * np.minimum(tt / dur, 1.0)) ** 0.7
    x = peak_eq(peak_eq(x, 850.0, 2.0, 2.6), 1900.0, 2.5, 1.8) + 0.12 * bp(noise(m), 900.0, 4000.0)
    return finish(room(lp(x, 3600.0), 0.5, 0.14), -3.0)


# --- ambience ----------------------------------------------------------------------

def loopify(x: np.ndarray, length: int, fade: int) -> np.ndarray:
    """Cross-fades the [fade] samples past the end into the start, so that
    the loop has no seam. [x] must be at least length + fade long."""
    out = x[:length].copy()
    k = np.linspace(0.0, 1.0, fade)
    w_in = np.sin(k * np.pi / 2)
    w_out = np.cos(k * np.pi / 2)
    if out.ndim == 2:
        w_in = w_in[:, None]
        w_out = w_out[:, None]
    out[:fade] = out[:fade] * w_in + x[length:length + fade] * w_out
    return out


def pan(x: np.ndarray, p: float) -> np.ndarray:
    a = (p + 1.0) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1) * 1.4142


def scatter(bed: np.ndarray, length: int, sound: np.ndarray, at: float, gain: float, p: float) -> None:
    """Places a one-shot in a stereo loop, wrapping past the end."""
    st = pan(sound, p) * gain
    i = n_(at) % length
    m = min(st.shape[0], bed.shape[0] - i)
    bed[i:i + m] += st[:m]
    if st.shape[0] > m:
        rest = st[m:]
        bed[: rest.shape[0]] += rest


def hall(x: np.ndarray, seconds: float, wet: float, bright: float = 3500.0) -> np.ndarray:
    """Reverb for a loop: the tail that rings past the end is folded back
    onto the start, so the loop point has no seam."""
    m = n_(seconds)
    t = np.arange(m) / m
    ir = rng.standard_normal((m, 2)) * np.exp(-6.9 * t)[:, None]
    ir = lp(hp(ir, 150.0), bright)
    ir[: n_(0.02)] = 0.0
    ir /= np.sqrt(np.sum(ir * ir, axis=0))
    full = np.stack([signal.fftconvolve(x[:, c], ir[:, c]) for c in range(2)], axis=1)
    return x + wrap_fold(full, x.shape[0]) * wet


def looped(fn, x: np.ndarray) -> np.ndarray:
    """Runs a filter over a loop as if it had always been playing: over two
    copies end to end, keeping the second."""
    return fn(np.concatenate([x, x]))[x.shape[0]:]


def wind(n: int, cutoff: float, gusts: float) -> np.ndarray:
    sides = []
    for _ in range(2):
        w = lp(noise(n), cutoff, 2)
        sides.append(w * np.clip(1.0 + gusts * drift(n, 0.15), 0.15, 3.0))
    return np.stack(sides, axis=1)


def wrap_fold(bed: np.ndarray, length: int) -> np.ndarray:
    out = bed[:length].copy()
    rest = bed[length:]
    while rest.shape[0] > 0:
        out[: min(length, rest.shape[0])] += rest[:length]
        rest = rest[length:]
    return out


def amb_night(seconds: float = 24.0) -> np.ndarray:
    length = n_(seconds)
    fade = n_(3.0)
    bed = wind(length + fade, 380.0, 0.6) * 0.5
    bed = loopify(bed, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(2.0), 2))])
    for c in range(5):
        f = rng.uniform(4100.0, 4800.0)
        p = rng.uniform(-0.9, 0.9)
        g = rng.uniform(0.03, 0.08)
        period = rng.uniform(0.55, 0.95)
        at = rng.uniform(0.0, period)
        while at < seconds:
            syll = rng.integers(2, 5)
            dur = syll / 28.0
            m = n_(dur)
            tt = t_(m)
            chirp = np.sin(TAU * f * tt) * np.maximum(0.0, np.sin(TAU * 28.0 * tt)) ** 2
            scatter(bed, length, chirp, at, g, p)
            at += period * rng.uniform(0.85, 1.2)
    for at in (7.0, 7.9, 8.35, 19.0, 19.6):
        m = n_(0.42)
        tt = t_(m)
        hoot = np.sin(TAU * np.cumsum(390.0 - 40.0 * tt / 0.42) / SR) * np.sin(np.pi * tt / 0.42) ** 1.5
        scatter(bed, length, lp(hoot, 900.0), at, 0.05, -0.6)
    return hall(wrap_fold(bed, length), 1.4, 0.25, 3000.0)


def amb_day(seconds: float = 24.0) -> np.ndarray:
    length = n_(seconds)
    fade = n_(3.0)
    total = length + fade
    t = t_(total)
    bed = wind(total, 520.0, 0.5) * 0.35
    for c in range(2):
        buzz = bp(noise(total), 4200.0, 7200.0)
        rate = rng.uniform(38.0, 55.0)
        cycle = 0.55 + 0.45 * np.sin(TAU * t / rng.uniform(6.0, 11.0) + rng.uniform(0, TAU))
        bed[:, c] += buzz * (0.5 + 0.5 * np.sin(TAU * rate * t)) ** 3 * cycle * 0.05
    bed = loopify(bed, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(2.0), 2))])
    for _ in range(26):
        at = rng.uniform(0.0, seconds)
        p = rng.uniform(-0.9, 0.9)
        for k in range(rng.integers(2, 6)):
            m = n_(rng.uniform(0.05, 0.12))
            tt = np.linspace(0.0, 1.0, m)
            f0, f1 = rng.uniform(2600, 4200), rng.uniform(3000, 5200)
            chirp = np.sin(TAU * np.cumsum(f0 + (f1 - f0) * tt) / SR) * np.sin(np.pi * tt)
            scatter(bed, length, chirp, at + k * rng.uniform(0.09, 0.16), rng.uniform(0.008, 0.025), p)
    # A bronze-smith at work somewhere in the lower town.
    at = 3.0
    while at < seconds:
        for k in range(rng.integers(3, 7)):
            scatter(bed, length, lp(bronze(0.6, rng.uniform(1750, 1850), 0.15, 0.7), 5000.0), at + k * 0.42,
                    0.012, 0.55)
        at += rng.uniform(5.0, 9.0)
    return hall(wrap_fold(bed, length), 1.2, 0.18, 4000.0)


TALK = [
    "Pour me another cup.", "Ten years! Ten years of it!", "They burned their huts and sailed.",
    "To Athena, who has saved the city.", "Did you see the size of the thing?", "My father fought at the ships.",
    "Sing us the one about Heracles.", "More wine here!", "They say it is an offering.",
    "Tomorrow I will walk to the shore and look.", "Laocoon was a fool.", "Where is the singer?",
    "Ha! Ha ha ha!", "Drink, brother, drink!", "No more watches on the wall.", "The plain is empty at last.",
]
CROWD = ["am_adam", "am_echo", "am_eric", "am_liam", "am_michael", "am_puck", "bm_daniel", "bm_lewis", "bm_fable",
         "af_bella", "af_sarah", "bf_emma", "bf_lily", "af_nicole"]


def amb_feast(seconds: float = 24.0) -> np.ndarray:
    """The Trojans celebrating round the horse, heard from inside it."""
    length = n_(seconds)
    bed = np.zeros((length + n_(6.0), 2))
    lines = [speak(CROWD[i % len(CROWD)], text=TALK[i % len(TALK)], speed=rng.uniform(0.95, 1.15))
             for i in range(28)]
    for i, line in enumerate(lines):
        scatter(bed, length, line, rng.uniform(0.0, seconds), rng.uniform(0.25, 0.6), rng.uniform(-0.8, 0.8))
    beat = 60.0 / 104.0
    k = 0
    while k * beat < seconds:
        drum = thump(0.3, 140.0, 80.0, 0.02, 0.07) + pad(click(0.05, 300.0, 1500.0, 0.01), n_(0.3)) * 0.5
        scatter(bed, length, drum, k * beat, 0.5 if k % 4 == 0 else 0.3, 0.3)
        k += 1
    notes = [164.81, 174.61, 196.0, 220.0, 246.94, 293.66]
    at = 0.3
    while at < seconds:
        scatter(bed, length, lyre_note(notes[rng.integers(0, len(notes))] * 2.0, 1.8), at, 0.25, -0.4)
        at += rng.choice([beat, beat * 0.5, beat * 1.5])
    bed = wrap_fold(bed, length)
    # Through the planks: the timber keeps the low murmur and loses the rest.
    bed = looped(lambda b: lp(b, 650.0, 4) + peak_eq(lp(b, 300.0), 180.0, 2.0, 1.8) * 0.4, bed)
    return hall(bed, 1.8, 0.35, 1200.0)


def amb_battle(seconds: float = 24.0, cries: list = None) -> np.ndarray:
    """The fighting before the gate: a sea of men and bronze."""
    length = n_(seconds)
    fade = n_(3.0)
    total = length + fade
    roar = np.stack([bp(noise(total), 160.0, 1400.0) for _ in range(2)], axis=1)
    surge = 1.0 + 0.5 * np.clip(drift(total, 0.4), -0.8, 1.5)
    roar *= surge[:, None] * 0.25
    bed = loopify(roar, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(3.0), 2))])
    for maker, count, gain in ((clang, 26, 0.12), (block, 30, 0.18), (hit_pierce, 14, 0.14), (hit_cut, 14, 0.14),
                               (whoosh_slash, 14, 0.06), (fall, 6, 0.12)):
        for _ in range(count):
            near = rng.uniform(0.15, 1.0)
            s = maker()
            s = lp(s, 1500.0 + 9000.0 * near)
            scatter(bed, length, s, rng.uniform(0.0, seconds), gain * near, rng.uniform(-1.0, 1.0))
    for _ in range(26):
        s = cries[rng.integers(0, len(cries))]
        near = rng.uniform(0.2, 0.8)
        scatter(bed, length, lp(s, 1200.0 + 4000.0 * near), rng.uniform(0.0, seconds), 0.2 * near,
                rng.uniform(-1.0, 1.0))
    scatter(bed, length, lp(horn_blast(2.0, 150.0), 2500.0), 9.0, 0.12, -0.7)
    return hall(wrap_fold(bed, length), 2.4, 0.4, 3000.0)


def amb_sack(seconds: float = 24.0, cries: list = None, battle: np.ndarray = None) -> np.ndarray:
    """The city burning: fire roaring in the roofs, timber falling, fighting
    in the streets."""
    length = n_(seconds)
    fade = n_(3.0)
    total = length + fade
    t = t_(total)
    roar = np.stack([lp(noise(total), 600.0, 2) * (1.0 + 0.4 * np.sin(TAU * t / 7.0 + c)) for c in range(2)], axis=1)
    crack = np.stack([crackle(total / SR, 90.0, 1500.0, 9000.0) for _ in range(2)], axis=1)
    bed = loopify(roar * 0.5 + crack * 1.5, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(3.0), 2))])
    for at in (4.0, 15.0):
        crash = heavy_thud(1.0) + crackle(1.0, 400.0, 800.0, 6000.0, env(n_(1.0), 0.01, 0.35)) * 2.0
        scatter(bed, length, crash, at, 0.3, rng.uniform(-0.7, 0.7))
    for _ in range(16):
        s = cries[rng.integers(0, len(cries))]
        near = rng.uniform(0.2, 0.7)
        scatter(bed, length, lp(s, 1500.0 + 3000.0 * near), rng.uniform(0.0, seconds), 0.2 * near,
                rng.uniform(-1.0, 1.0))
    out = hall(wrap_fold(bed, length), 2.0, 0.3, 3000.0)
    return out + battle * 0.45


def waves(total: int, depth: float, period: float) -> np.ndarray:
    """Open water: a broad wash rising and falling with the swell, and the
    hiss of each crest as it breaks."""
    t = t_(total)
    sides = []
    for c in range(2):
        rise = 0.55 + 0.45 * np.sin(TAU * t / period + c * 1.3) * (0.8 + 0.2 * np.sin(TAU * t / (period * 2.7)))
        body = lp(noise(total), 420.0, 2) * rise * depth
        hiss = bp(noise(total), 1800.0, 7000.0) * np.clip(rise - 0.6, 0.0, 1.0) ** 2 * 1.6
        sides.append(body + hiss)
    return np.stack(sides, axis=1)


def amb_sea(seconds: float = 24.0) -> np.ndarray:
    """At sea in a black ship: the swell along the hull, water slapping the
    planks, the creak of the oars in their leather loops, wind in the stays."""
    length = n_(seconds)
    fade = n_(3.0)
    total = length + fade
    bed = waves(total, 1.0, 6.0) * 0.6 + wind(total, 700.0, 0.7) * 0.25
    bed = loopify(bed, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(2.0), 2))])
    # Oars: a stroke every few seconds, the creak and the dip together.
    stroke = 60.0 / 22.0
    k = 0
    while k * stroke < seconds:
        at = k * stroke
        for side in (-0.7, 0.7):
            scatter(bed, length, creak(0.35, 260.0, 190.0, 0.4) * 0.5, at + rng.uniform(0, 0.05), 0.18, side)
            scatter(bed, length, bp(noise(n_(0.3)), 500.0, 3000.0) * env(n_(0.3), 0.02, 0.1), at + 0.25, 0.12, side)
        k += 1
    for _ in range(14):
        slap = lp(noise(n_(0.25)), 1500.0) * env(n_(0.25), 0.003, 0.06)
        scatter(bed, length, slap, rng.uniform(0, seconds), rng.uniform(0.15, 0.3), rng.uniform(-0.5, 0.5))
    for _ in range(5):
        at = rng.uniform(0, seconds)
        m = n_(0.5)
        tt = t_(m)
        gull = np.sin(TAU * np.cumsum(1500.0 + 700.0 * np.sin(np.pi * tt / 0.5)) / SR) * np.sin(np.pi * tt / 0.5) ** 2
        scatter(bed, length, bp(gull, 900.0, 5000.0), at, 0.02, rng.uniform(-0.9, 0.9))
    return hall(wrap_fold(bed, length), 1.0, 0.1, 4000.0)


def amb_cave(seconds: float = 24.0) -> np.ndarray:
    """Inside the giant's cave: the fire, the flocks shifting in their folds,
    water dripping, and the sea far below beyond the stone."""
    length = n_(seconds)
    fade = n_(3.0)
    total = length + fade
    bed = np.stack([crackle(total / SR, 30.0, 1200.0, 7000.0) for _ in range(2)], axis=1) * 0.8
    bed += np.stack([lp(noise(total), 300.0) for _ in range(2)], axis=1) * 0.2
    bed += lp(waves(total, 1.0, 7.0), 250.0, 3) * 0.25
    bed = loopify(bed, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(3.0), 2))])
    for _ in range(18):
        m = n_(0.08)
        tt = t_(m)
        drip = np.sin(TAU * np.cumsum(np.linspace(1400.0, 2400.0, m)) / SR) * np.exp(-tt / 0.015)
        scatter(bed, length, drip, rng.uniform(0, seconds), rng.uniform(0.04, 0.1), rng.uniform(-0.9, 0.9))
    for _ in range(9):
        # A ewe calling for her lamb, muffled by wool and stone.
        m = n_(0.7)
        tt = t_(m)
        f = rng.uniform(300.0, 420.0) * (1.0 + 0.03 * np.sin(TAU * 7.0 * tt))
        bleat = signal.sawtooth(TAU * np.cumsum(f) / SR) * np.sin(np.pi * tt / 0.7) ** 1.5
        bleat *= 0.6 + 0.4 * np.sin(TAU * 11.0 * tt)
        scatter(bed, length, lp(peak_eq(bleat, 900.0, 2.0, 2.0), 2200.0), rng.uniform(0, seconds), 0.05,
                rng.uniform(-0.8, 0.8))
    return hall(wrap_fold(bed, length), 2.6, 0.45, 2200.0)


def amb_erebus(seconds: float = 32.0) -> np.ndarray:
    """The shore of the dead: a hollow wind, black water somewhere below, the
    rivers falling behind the rock, and voices in it that are almost words."""
    length = n_(seconds)
    fade = n_(4.0)
    total = length + fade
    t = t_(total)
    low = np.stack([lp(noise(total), 90.0, 3) * (1.0 + 0.4 * np.sin(TAU * t / 11.0 + c * 1.7)) for c in range(2)], axis=1)
    bed = low * 1.1 + wind(total, 520.0, 1.0) * 0.55
    # The wind finds a hollow and sings in it, two notes a low fifth apart,
    # never quite steady.
    for c, (f, p) in enumerate(((73.4, -0.5), (110.0, 0.5), (146.8, 0.1))):
        hum = np.sin(TAU * np.cumsum(f * (1.0 + 0.004 * np.sin(TAU * t / (7.0 + c * 2.3)))) / SR)
        hum *= (0.5 + 0.5 * np.sin(TAU * t / (9.0 + 3.0 * c) + c * 2.0)) ** 2
        bed += pan(hum, p) * (0.055 if c < 2 else 0.028)
    fall = lp(noise(total), 700.0) * 0.10
    bed += pan(fall, 0.15)
    bed = loopify(bed, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(4.0), 2))])
    for _ in range(11):
        sigh = ghost_breath(rng.uniform(1.4, 2.6))
        scatter(bed, length, sigh, rng.uniform(0, seconds), rng.uniform(0.05, 0.14), rng.uniform(-1.0, 1.0))
    return hall(wrap_fold(bed, length), 3.8, 0.55, 1900.0)


def amb_strait(seconds: float = 24.0) -> np.ndarray:
    """The strait: Charybdis sucking down the sea with a roar, the surf on
    Scylla's cliff, spray and wind."""
    length = n_(seconds)
    fade = n_(3.0)
    total = length + fade
    t = t_(total)
    churn = np.stack([lp(noise(total), 160.0, 3) * (1.0 + 0.5 * np.sin(TAU * t / 8.0 + c)) for c in range(2)], axis=1)
    bed = churn * 1.4 + waves(total, 1.2, 4.0) * 0.8 + wind(total, 1200.0, 1.0) * 0.35
    bed = loopify(bed, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(3.0), 2))])
    for _ in range(10):
        crash = lp(noise(n_(1.6)), 2500.0) * env(n_(1.6), 0.08, 0.5)
        scatter(bed, length, crash, rng.uniform(0, seconds), rng.uniform(0.2, 0.4), rng.uniform(-1.0, 1.0))
    return hall(wrap_fold(bed, length), 2.0, 0.3, 3000.0)


def amb_storm(seconds: float = 26.0) -> np.ndarray:
    """Poseidon's storm: the wind screaming in gusts through a stay, rain
    driven on the water, and seas breaking near and far."""
    length = n_(seconds)
    fade = n_(3.0)
    total = length + fade
    t = t_(total)
    gust = np.stack([0.62 + 0.38 * np.sin(TAU * t / 6.7 + c * 0.9) * np.sin(TAU * t / 11.3 + 0.7 + c) for c in range(2)], axis=1)
    bed = wind(total, 1900.0, 1.0) * gust * 0.9
    howl = np.stack([sweep(noise(total), 420.0 + 190.0 * np.sin(TAU * t / 5.1 + c) + 90.0 * np.sin(TAU * t / 1.9), 14.0) for c in range(2)], axis=1)
    bed += howl * gust ** 2 * 0.5
    rain = np.stack([hp(lp(noise(total), 9000.0), 2300.0) for _ in range(2)], axis=1)
    bed += rain * (0.10 + 0.05 * gust)
    bed += waves(total, 1.5, 3.4) * 1.0
    bed = loopify(bed, length, fade)
    bed = np.concatenate([bed, np.zeros((n_(3.0), 2))])
    for _ in range(9):
        crash = lp(noise(n_(2.2)), 1700.0) * env(n_(2.2), 0.12, 0.6)
        scatter(bed, length, crash, rng.uniform(0, seconds), rng.uniform(0.25, 0.5), rng.uniform(-1.0, 1.0))
    return hall(wrap_fold(bed, length), 1.4, 0.18, 3600.0)


def far(x: np.ndarray) -> np.ndarray:
    """The same fighting heard from inside the walls."""
    return hall(looped(lambda b: lp(b, 900.0, 3), x), 2.6, 0.5, 1500.0)


def amb_level(x: np.ndarray, target_db: float) -> np.ndarray:
    x = looped(lambda b: hp(b, 40.0), x)
    rms = np.sqrt(np.mean(x * x))
    x = x * 10 ** (target_db / 20.0) / max(rms, 1e-9)
    return np.tanh(x * 1.1) / 1.1


# --- output -------------------------------------------------------------------------

def write_ogg(path: Path, x: np.ndarray, quality: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    channels = 1 if x.ndim == 1 else x.shape[1]
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2").tobytes()
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(channels), "-i", "-",
         "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
         "-flags:a", "+bitexact", str(path)],
        input=pcm, check=True)


# name -> (maker, variants). A maker takes no argument, or the variant index.
EFFECTS = {
    "whoosh_thrust": (whoosh_thrust, 4), "whoosh_slash": (whoosh_slash, 4), "whoosh_throw": (whoosh_throw, 3),
    "hit_pierce": (hit_pierce, 5), "hit_cut": (hit_cut, 5), "hit_head": (hit_head, 4),
    "block": (block, 5), "clang": (clang, 4), "stab": (stab, 3), "fall": (fall, 4), "spear_stick": (spear_stick, 3),
    "step": (step, 8), "gear_step": (gear_step, 6), "parry": (parry, 4), "effort": (effort, 8),
    "grunt": (grunt, 8), "hurt": (hurt, 5), "death": (death, 8), "shout": (shout, 6),
    "pickup": (pickup, 1), "objective": (objective, 1), "horn": (horn, 1), "alarm": (alarm, 1), "bar": (bar, 1),
    "gate": (gate, 1), "knock": (knock, 1), "hatch": (hatch, 1), "cloth": (cloth, 3), "wood": (wood, 2),
    "sheathe": (sheathe, 2), "fire": (fire_burst, 2), "thunder": (thunder, 2),
    "helmet": (helmet, 1), "splash": (splash, 3), "roar": (roar, 3),
    "chop": (chop, 4), "sizzle": (sizzle, 3), "hiss": (hiss, 1), "knead": (knead, 3), "rope": (rope, 3),
    "pour": (pour, 1), "gulp": (gulp, 2), "bow_draw": (bow_draw, 2), "bow_loose": (bow_loose, 3), "bow_sing": (bow_sing, 1),
    "wade": (wade, 6), "flood": (flood, 2),
    "peg": (peg, 4), "leaves": (leaves, 3), "crack": (crack, 2), "timber": (timber, 1), "great_wave": (great_wave, 2),
    "shade_breath": (shade_breath, 4), "shade_cry": (shade_cry, 5), "thousands": (thousands, 1), "dig": (dig, 4), "sow": (sow, 2),
    "bleat": (bleat, 2),
}
VOICED = {"grunt", "hurt", "death", "shout", "effort", "roar", "gulp", "shade_cry", "bleat"}
AMBIENCE = ["night", "day", "feast", "battle", "battle_far", "sack", "sea", "cave", "strait", "erebus", "storm"]
SEEDED = {"sea", "cave", "strait", "erebus", "storm"}


def main() -> None:
    global rng, _model_dir
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="/opt/kokoro")
    ap.add_argument("names", nargs="*", help="effects or ambiences to render (default: all)")
    opts = ap.parse_args()
    _model_dir = Path(opts.model)
    wanted = set(opts.names) or set(EFFECTS) | set(AMBIENCE)
    unknown = wanted - set(EFFECTS) - set(AMBIENCE)
    if unknown:
        sys.exit("unknown: " + ", ".join(sorted(unknown)))

    index_path = SFX_OUT / "index.json"
    index = json.loads(index_path.read_text()) if index_path.exists() else {}
    for name, (maker, count) in EFFECTS.items():
        if name not in wanted:
            continue
        sizes = []
        for i in range(count):
            # Each variant has its own seed, so rendering one never changes another.
            rng = np.random.default_rng(abs(hash_name(name)) + i)
            x = maker(i) if name in VOICED else maker()
            write_ogg(SFX_OUT / f"{name}_{i + 1}.ogg", x, 5)
            sizes.append(x.size / SR)
        index[name] = count
        print(f"{name:<14} {count} x {min(sizes):.2f}-{max(sizes):.2f} s")
    index_path.parent.mkdir(parents=True, exist_ok=True)
    index_path.write_text(json.dumps(dict(sorted(index.items())), indent=2) + "\n")

    if wanted & set(AMBIENCE):
        rng = np.random.default_rng(1184)
        cries = [grunt(i) for i in range(8)] + [death(i) for i in range(8)] + [shout(i) for i in (1, 3)]
        battle = amb_battle(cries=cries)
        made = {
            "night": lambda: amb_night(), "day": lambda: amb_day(), "feast": lambda: amb_feast(),
            "battle": lambda: battle, "battle_far": lambda: far(battle),
            "sack": lambda: amb_sack(cries=cries, battle=battle),
            "sea": lambda: amb_sea(), "cave": lambda: amb_cave(), "strait": lambda: amb_strait(),
            "erebus": lambda: amb_erebus(), "storm": lambda: amb_storm(),
        }
        levels = {"night": -24.0, "day": -25.0, "feast": -21.0, "battle": -18.0, "battle_far": -22.0, "sack": -18.0,
                  "sea": -22.0, "cave": -25.0, "strait": -18.0, "erebus": -23.0, "storm": -17.0}
        for name in AMBIENCE:
            if name not in wanted:
                continue
            if name in SEEDED:
                # Its own seed: rendering it alone gives the same loop as rendering all.
                rng = np.random.default_rng(hash_name(name))
            x = amb_level(made[name](), levels[name])
            write_ogg(AMB_OUT / f"{name}.ogg", x, 2)
            print(f"{name:<14} {x.shape[0] / SR:.1f} s loop  {(AMB_OUT / (name + '.ogg')).stat().st_size // 1024} KB")


def hash_name(name: str) -> int:
    # Python's own hash() of a string changes from run to run.
    h = 2166136261
    for ch in name.encode():
        h = ((h ^ ch) * 16777619) & 0xFFFFFFFF
    return h


if __name__ == "__main__":
    main()
