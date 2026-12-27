#!/usr/bin/env python3
"""Renders every spoken line of the missions to WAV files.

    python3 tools/audio/make_voices.py [--model DIR] [--only horse/helen_1 | --mission cyclops]

Reads assets/data/missions/*.json and writes
assets/audio/voice/<mission>/<key>.wav for each entry of "lines" (with its
lip track in assets/audio/voice/<mission>/lips.json), and
assets/audio/voice/<mission>/text_<key>.wav for the narrated texts (intro,
ending, defeats). The game looks files up by those names; a line with no file
is simply shown without a voice.

The voices are synthetic: Kokoro v1.0 (Apache-2.0), run locally through
kokoro-onnx. Nothing here is a recording of a person. The model is not part of
the repository; fetch kokoro-v1.0.onnx and voices-v1.0.bin from the
kokoro-onnx releases and point --model at the directory that holds them.

Needs: pip install kokoro-onnx numpy scipy.
"""

import argparse
import json
import re
import sys
from pathlib import Path

import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
MISSIONS = ROOT / "assets" / "data" / "missions"
OUT = ROOT / "assets" / "audio" / "voice"
RATE = 24000
LANG = "en-gb"

# Speaker -> (voice, speed, pitch, effect). Mortals keep the model's own
# pitch: shifting it (speeding the line up, then slowing it back down)
# moves the formants with it, and the voice stops sounding like a person.
# Only the gods and the giants, who should not sound like men, are shifted.
CAST = {
    "": ("bm_fable", 0.9, 1.0, "narrator"),
    # Odysseus: a voice of his own, blended from two (see render).
    "Odysseus": ("bm_daniel*bm_lewis", 0.94, 0.97, "dry"),
    "Menelaus": ("bm_lewis", 0.95, 1.0, "dry"),
    "Diomedes": ("bm_daniel", 0.97, 1.0, "dry"),
    "Helen": ("bf_isabella", 0.9, 1.0, "outside"),
    "Sinon": ("am_echo", 0.98, 1.0, "outside"),
    "Athena": ("bf_alice", 0.86, 0.98, "god"),
    "Agamemnon": ("am_fenrir", 0.95, 1.0, "field"),
    "Deiphobus": ("am_eric", 0.94, 1.0, "dry"),
    "Andromache": ("bf_emma", 0.92, 1.0, "dry"),
    "Hector": ("bm_george", 0.93, 1.0, "dry"),
    "Paris": ("am_michael", 0.96, 1.0, "dry"),
    "Trojan": ("am_liam", 1.04, 1.0, "field"),
    "Patroclus": ("am_adam", 0.96, 1.0, "dry"),
    "Apollo": ("am_onyx", 0.84, 0.88, "god"),
    "Companion": ("am_liam", 1.0, 1.0, "dry"),
    "Polyphemus": ("am_onyx", 0.86, 0.74, "giant"),
    "Cyclops": ("am_fenrir", 0.9, 0.78, "field"),
    # Diomedes' day: two Trojans who must not sound alike.
    "Pandarus": ("am_eric", 0.96, 1.0, "dry"),
    "Aeneas": ("am_adam", 0.95, 1.0, "dry"),
    # Ithaca.
    "Penelope": ("bf_lily", 0.9, 1.0, "dry"),
    "Telemachus": ("am_puck", 0.97, 1.0, "dry"),
    "Eumaeus": ("am_santa", 0.93, 1.0, "dry"),
    "Antinous": ("am_eric", 0.98, 1.0, "dry"),
    "Eurymachus": ("am_michael", 0.98, 1.0, "dry"),
    "Leodes": ("am_echo", 0.94, 1.0, "dry"),
    "Suitor": ("am_liam", 1.02, 1.0, "dry"),
    "Eurycleia": ("bf_isabella", 0.86, 1.0, "dry"),
    # The river, the wall and the hut. Achilles: young, and used to being
    # heard; Priam is the oldest voice in the war.
    "Achilles": ("am_michael*am_fenrir", 0.95, 1.0, "dry"),
    "Lycaon": ("am_puck", 1.0, 1.0, "dry"),
    "Asteropaeus": ("bm_lewis*am_onyx", 0.96, 1.0, "dry"),
    "Scamander": ("bm_george*am_onyx", 0.8, 0.8, "god"),
    "Priam": ("am_santa*bm_george", 0.84, 1.0, "dry"),
    "Hecuba": ("bf_isabella*bf_emma", 0.88, 1.0, "dry"),
    "Myrmidon": ("am_liam", 1.02, 1.0, "field"),
    # The dead. They are his own people, so they sound like people; the
    # place they stand in is what is strange.
    "Circe": ("bf_alice*bf_isabella", 0.88, 1.0, "god"),
    "Elpenor": ("am_puck*am_liam", 0.92, 1.0, "shade"),
    "Tiresias": ("bm_george*am_santa", 0.82, 0.97, "shade"),
    "Anticleia": ("bf_emma*bf_isabella", 0.86, 1.0, "shade"),
    "Shade of Achilles": ("am_michael*am_fenrir", 0.88, 1.0, "shade"),
    "Eurylochus": ("am_eric", 0.98, 1.0, "dry"),
    # The ships. Ajax: the biggest of them, slow and from the chest; his
    # brother is quicker and lighter.
    "Ajax": ("am_onyx*am_fenrir", 0.93, 1.0, "dry"),
    "Teucer": ("bm_daniel*am_puck", 1.0, 1.0, "dry"),
    "Achaean": ("am_liam", 1.06, 1.0, "field"),
    # The raft. Calypso: a goddess, but in her own cave, near and warm; Ino,
    # who was a mortal once, out of the spray; the earthshaker, far off and
    # huge; and a girl of the Phaeacians.
    "Calypso": ("af_bella*bf_emma", 0.9, 1.0, "dry"),
    "Ino": ("af_nicole*bf_lily", 0.92, 1.0, "god"),
    "Poseidon": ("am_onyx*bm_george", 0.8, 0.78, "god"),
    "Nausicaa": ("af_heart*bf_lily", 0.98, 1.0, "dry"),
    # Two voices in one: the Sirens sing together ("our two voices").
    "Sirens": ("bf_alice+af_nicole", 0.82, 1.0, "sirens"),
}

# Narrated entries of "text" (the source note after a blank line is not read).
NARRATED = ["intro", "end_text", "death_text", "alarm_text", "anticlus_text"]
# Narrated later, rendered after every job in NARRATED. A line's seed is its
# place in the job list, so these go last and no recording already made moves.
LATER_NARRATED = ["slain_text", "burnt_text", "cliff_text"]
# Lines added to a mission after its voices were made: rendered after every
# other job (see LATER_NARRATED), mission -> keys.
LATER_LINES = {
    "duel": ["paris_cast", "paris_cast_hit", "paris_cast_miss", "menelaus_cast", "menelaus_miss",
             "menelaus_4", "paris_4", "sword_breaks", "menelaus_5", "drag", "helmet_flung", "mist",
             "seeks", "agamemnon_1"],
    "diomedes": ["pandarus_2", "sthenelus", "stone"],
}
# Missions made later still: all their jobs come after everything above, in
# this order. Add a new mission at the end.
LATER_MISSIONS = ["achilles", "hades", "ships", "raft"]

# The model's dictionary does not know Homer. Phonemes for the names it gets
# wrong, in the notation espeak-ng produces for British English.
LEXICON = {
    "Menelaus": "mˌɛnɪlˈeɪəs",
    "Calypso": "kɐlˈɪpsəʊ",
    "Ino": "ˈaɪnəʊ",
    "Nausicaa": "nɔːsˈɪkɪə",
    "Phaeacians": "fiːˈeɪʃənz",
    "Phaeacian": "fiːˈeɪʃən",
    "Scheria": "skˈɪəɹɪə",
    "Pleiades": "plˈaɪədiːz",
    "Styx": "stˈɪks",
    "Delos": "dˈiːlɒs",
    "Hermes": "hˈɜːmiːz",
    # Diomedes' day and the raid: the model says Aeneas with the stress wrong,
    # Rhesus with the wrong vowel, and Tydeus with a clipped last syllable.
    "Aeneas": "ɪnˈiːəs",
    "Rhesus": "ɹˈiːsəs",
    "Tydeus": "tˈaɪdiːəs",
    "Diomedes": "dˌaɪəmˈiːdiːz",
    "Aegialeia": "ˌiːdʒɪəlˈaɪə",
    "Anticlus": "ˈantɪkləs",
    "Laodamia": "leɪˌɒdəmˈaɪə",
    "Sinon": "sˈaɪnɒn",
    "Tenedos": "tˈɛnɪdɒs",
    "Laertes": "leɪˈɜːtiːz",
    "Odysseus": "əʊdˈɪsjuːs",
    "Scaean": "sˈiːən",
    "Deiphobus": "diːˈɪfəbəs",
    "Atreides": "ɐtɹˈaɪdiːz",
    "Achaeans": "ɐkˈiːənz",
    "Achaean": "ɐkˈiːən",
    "Ilios": "ˈɪlɪɒs",
    "Priam": "pɹˈaɪəm",
    "Patroclus": "pətɹˈɒkləs",
    "Myrmidons": "mˈɜːmɪdɒnz",
    "Euphorbus": "juːfˈɔːbəs",
    "Panthous": "pˈanθəʊəs",
    "Lycians": "lˈɪsiənz",
    "Andromache": "andɹˈɒməki",
    "Scamander": "skəmˈandə",
    "Argos": "ˈɑːɡɒs",
    "Agamemnon": "ˌaɡəmˈɛmnɒn",
    "Ismarus": "ˈɪzməɹəs",
    "Cicones": "sˈɪkəniːz",
    "Maron": "mˈeəɹɒn",
    "Thrace": "θɹˈeɪs",
    "Ithaca": "ˈɪθəkə",
    "Parnassus": "pɑːnˈasəs",
    "Penelope": "pɪnˈɛləpi",
    "Telemachus": "tɪlˈɛməkəs",
    "Eumaeus": "juːmˈiːəs",
    "Philoetius": "fɪlˈiːʃəs",
    "Antinous": "antˈɪnəʊəs",
    "Eurymachus": "jʊəɹˈɪməkəs",
    "Leodes": "liːˈəʊdiːz",
    "Melanthius": "mɪlˈanθɪəs",
    "Eurycleia": "jʊəɹɪklˈaɪə",
    "Cronos": "kɹˈəʊnɒs",
    "Hecuba": "hˈɛkjʊbə",
    "Lycaon": "laɪkˈeɪɒn",
    "Polydamas": "pəlˈɪdəməs",
    "Paeonia": "piːˈəʊnɪə",
    "Asteropaeus": "ˌastəɹəpˈiːəs",
    "Pelegon": "pˈɛlɪɡɒn",
    "Axius": "ˈaksɪəs",
    "Peleus": "pˈiːliəs",
    "Peleides": "pɪlˈaɪdiːz",
    "Phthia": "fθˈaɪə",
    "Hephaestus": "hɪfˈiːstəs",
    "Phoebus": "fˈiːbəs",
    "Tiresias": "taɪɹˈiːsɪəs",
    "Anticleia": "ˌantɪklˈaɪə",
    "Elpenor": "ɛlpˈiːnɔː",
    "Circe": "sˈɜːsi",
    "Persephone": "pəsˈɛfəni",
    "Erebus": "ˈɛɹɪbəs",
    "Cimmerians": "sɪmˈɪəɹɪənz",
    "Oceanus": "əʊsˈɪənəs",
    "Hades": "hˈeɪdiːz",
    "Neoptolemus": "nˌiːɒptˈɒlɪməs",
    "Telamon": "tˈɛləmən",
    "Theban": "θˈiːbən",
    "Thrinacia": "θɹɪnˈeɪʃə",
    "Eurylochus": "jʊəɹˈɪləkəs",
    "Perimedes": "pˌɛɹɪmˈiːdiːz",
    "Teucer": "tjˈuːsə",
    "Caletor": "kəlˈiːtɔː",
    "Clytius": "klˈɪtɪəs",
    "Argives": "ˈɑːɡaɪvz",
    "Danaans": "dˈaneɪənz",
    "Dardanians": "dɑːdˈeɪnɪənz",
}
NAME = re.compile(r"\b(" + "|".join(sorted(LEXICON, key=len, reverse=True)) + r")\b")


def phonemes(kokoro, text: str) -> str:
    """Phonemes for a sentence, with the lexicon's names spliced in."""
    out = []
    pos = 0
    for m in NAME.finditer(text):
        before = text[pos:m.start()]
        if before.strip():
            out.append(kokoro.tokenizer.phonemize(before, LANG).strip())
        out.append(LEXICON[m.group(1)])
        pos = m.end()
    rest = text[pos:]
    if re.search(r"\w", rest):
        out.append(kokoro.tokenizer.phonemize(rest, LANG).strip())
    elif rest.strip():
        # Closing punctuation only: keep it so the sentence falls or rises.
        out[-1] += rest.strip()[0]
    joined = " ".join(p for p in out if p)
    return re.sub(r"\s+([,.!?;:])", r"\1", joined)


def trim(x: np.ndarray, pad: float = 0.03) -> np.ndarray:
    loud = np.flatnonzero(np.abs(x) > 0.012)
    if loud.size == 0:
        return x
    a = max(int(loud[0] - pad * RATE), 0)
    b = min(int(loud[-1] + pad * RATE), x.size)
    return x[a:b]


def reverb(x: np.ndarray, seconds: float, wet: float, bright: float, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(seconds * RATE)
    ir = rng.standard_normal(n) * np.exp(-6.9 * np.arange(n) / n)
    b, a = signal.butter(2, bright / (RATE / 2), "low")
    ir = signal.lfilter(b, a, ir)
    ir[: int(0.012 * RATE)] = 0.0
    ir /= np.sqrt(np.sum(ir * ir))
    tail = signal.fftconvolve(x, ir)
    out = np.zeros(tail.size)
    out[: x.size] = x
    return out + tail * wet


def effect(x: np.ndarray, kind: str, seed: int) -> np.ndarray:
    if kind == "narrator":
        return reverb(x, 0.9, 0.10, 5000.0, seed)
    if kind == "god":
        # A voice with no mouth: a long bright hall.
        return reverb(x, 2.6, 0.42, 6500.0, seed)
    if kind == "outside":
        # Heard through the planks of the horse.
        b, a = signal.butter(3, 1500.0 / (RATE / 2), "low")
        return reverb(signal.lfilter(b, a, x) * 1.5, 0.7, 0.22, 2500.0, seed)
    if kind == "giant":
        # A huge chest in a stone cave: low, boomy, and long in the rock.
        b, a = signal.butter(2, 3200.0 / (RATE / 2), "low")
        return reverb(signal.lfilter(b, a, x) * 1.3, 1.8, 0.34, 2200.0, seed)
    if kind == "sirens":
        # Over the water from the meadow: a wide, bright, lingering sound.
        return reverb(x, 3.4, 0.5, 7000.0, seed)
    if kind == "shade":
        # One of the dead: his own voice with a breath running under it that
        # is not his, in a place with no walls near. The words stay clear.
        rng = np.random.default_rng(seed + 77)
        b, a = signal.butter(1, 14.0 / (RATE / 2), "low")
        loud = np.maximum(signal.lfilter(b, a, np.abs(x)), 0.0)
        b, a = signal.butter(2, [900.0 / (RATE / 2), 5200.0 / (RATE / 2)], "band")
        air = signal.lfilter(b, a, rng.standard_normal(x.size)) * loud
        b, a = signal.butter(2, 210.0 / (RATE / 2), "high")
        return reverb(signal.lfilter(b, a, x) * 0.92 + air * 0.55, 2.3, 0.3, 3200.0, seed)
    if kind == "field":
        # A shout across open ground.
        b, a = signal.butter(2, 250.0 / (RATE / 2), "high")
        return reverb(signal.lfilter(b, a, x), 1.3, 0.28, 3500.0, seed)
    return reverb(x, 0.35, 0.06, 4500.0, seed)


def level(x: np.ndarray, target_db: float = -19.0) -> np.ndarray:
    speech = x[np.abs(x) > 0.01]
    rms = np.sqrt(np.mean(speech * speech)) if speech.size else 1.0
    x = x * (10 ** (target_db / 20.0) / max(rms, 1e-6))
    # Soft ceiling instead of hard clipping.
    return np.tanh(x * 1.1) / 1.1


def warm(x: np.ndarray) -> np.ndarray:
    """A voice close to the ear: a little more chest, a little less hiss
    (the model's sibilants are sharper than a mouth's)."""
    b, a = signal.butter(2, [120.0 / (RATE / 2), 320.0 / (RATE / 2)], "band")
    x = x + signal.lfilter(b, a, x) * 0.35
    b, a = signal.butter(2, [5200.0 / (RATE / 2), 9500.0 / (RATE / 2)], "band")
    return x - signal.lfilter(b, a, x) * 0.4


def breath(rng: np.random.Generator, strength: float = 1.0) -> np.ndarray:
    """A soft intake of breath through the mouth before a sentence: noise
    shaped like air over the tongue, rising and falling in a quarter second."""
    n = int(rng.uniform(0.22, 0.34) * RATE)
    t = np.linspace(0.0, 1.0, n)
    air = rng.standard_normal(n)
    b, a = signal.butter(2, [rng.uniform(500.0, 800.0) / (RATE / 2), rng.uniform(2400.0, 3400.0) / (RATE / 2)], "band")
    air = signal.lfilter(b, a, air)
    env = np.sin(np.pi * t ** 0.7) ** 2
    return air / max(np.abs(air).max(), 1e-9) * env * 0.035 * strength


# Pauses after a sentence, by how it ends (seconds, low and high).
PAUSE = {".": (0.3, 0.46), "!": (0.26, 0.4), "?": (0.34, 0.5), "…": (0.5, 0.7)}


def render(kokoro, speaker: str, text: str, seed: int) -> np.ndarray:
    voice, speed, pitch, kind = CAST.get(speaker, CAST[""])
    rng = np.random.default_rng(seed)
    sentences = [s for s in re.split(r"(?<=[.!?…])[\"']?\s+", text.strip()) if re.search(r"\w", s)]
    # People breathe in before they speak, and between sentences.
    parts = [breath(rng, 0.7), np.zeros(int(0.05 * RATE))] if kind != "sirens" else []
    for i, sentence in enumerate(sentences):
        ph = phonemes(kokoro, sentence)
        # No two sentences at quite the same pace; the last of a speech slows.
        pace = speed * rng.uniform(0.97, 1.03) * (0.97 if i == len(sentences) - 1 and i > 0 else 1.0)
        # A cry comes quicker and louder, a question more slowly; a long
        # sentence is run through a little faster than a short one.
        end = sentence.rstrip("\"' ")[-1:]
        lift = 0.0
        if end == "!":
            pace *= 1.05
            lift = 1.5
        elif end == "?":
            pace *= 0.97
        if len(sentence.split()) > 18:
            pace *= 1.02
        takes = []
        for k, one in enumerate(voice.split("+")):
            # "a*b": one voice between two, its style the mean of theirs.
            style = one
            if "*" in one:
                style = np.mean([kokoro.get_voice_style(v) for v in one.split("*")], axis=0).astype(np.float32)
            samples, rate = kokoro.create(ph, voice=style, speed=pace / pitch * (1.0 + 0.015 * k), is_phonemes=True)
            assert rate == RATE
            takes.append(trim(np.asarray(samples, dtype=np.float64)))
        x = np.zeros(max(t.size for t in takes) + int(0.018 * RATE) * (len(takes) - 1))
        for k, t in enumerate(takes):
            # A few milliseconds apart, as two singers never quite are together.
            start = int(0.018 * RATE) * k
            x[start:start + t.size] += t / len(takes) ** 0.5
        if pitch != 1.0:
            x = signal.resample(x, int(round(x.size / pitch)))
        parts.append(x * 10 ** ((rng.uniform(-1.0, 1.0) + lift) / 20.0))
        if i < len(sentences) - 1:
            lo, hi = PAUSE.get(sentence.rstrip("\"' ")[-1:], (0.28, 0.4))
            gap = rng.uniform(lo, hi)
            if kind != "sirens" and gap > 0.33:
                b = breath(rng, rng.uniform(0.5, 1.0))
                parts.append(np.zeros(int((gap - b.size / RATE) * 0.55 * RATE)))
                parts.append(b)
                parts.append(np.zeros(int((gap - b.size / RATE) * 0.45 * RATE)))
            else:
                parts.append(np.zeros(int(gap * RATE)))
    x = np.concatenate(parts)
    if kind not in ("god", "giant", "sirens", "shade"):
        x = warm(x)
    x = level(x)
    lips = lip_track(x)
    x = effect(x, kind, seed)
    fade = int(0.01 * RATE)
    x[:fade] *= np.linspace(0.0, 1.0, fade)
    x[-fade:] *= np.linspace(1.0, 0.0, fade)
    return np.clip(x, -1.0, 1.0), lips


# Frames a second of the lip track (see lip_track).
LIP_RATE = 30
# The lips move a little before the sound they make is heard.
LIP_LEAD = 2


def _band(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    b, a = signal.butter(2, [lo / (RATE / 2), hi / (RATE / 2)], "band")
    return signal.lfilter(b, a, x)


def lip_track(x: np.ndarray) -> str:
    """How the mouth moves, frame by frame, read from the dry voice before any
    reverb: for each 1/30 s, how open it is (0-9) and how wide (0 rounded as
    for "oo", 9 drawn back as for "ee"). Written as the open digits, a bar,
    and the wide digits. The game shapes the speaker's lips by it.

    Open follows the voiced energy (200-3000 Hz). Wide follows where that
    energy sits: front vowels carry it high (a second formant near 2 kHz),
    rounded back vowels low (near 800 Hz). A hum with nothing above it is
    m, b or p: the lips shut on it. A hiss with no voice under it (s, f, sh)
    leaves the teeth just parted."""
    hop = RATE // LIP_RATE
    n = x.size // hop

    def rms(y: np.ndarray) -> np.ndarray:
        y = y[: n * hop].reshape(n, hop)
        return np.sqrt(np.mean(y * y, axis=1))

    voiced = rms(_band(x, 200.0, 3000.0))
    low = rms(_band(x, 250.0, 900.0))
    high = rms(_band(x, 1500.0, 3200.0))
    hum = rms(_band(x, 90.0, 400.0))
    hiss = rms(_band(x, 4500.0, 9000.0))
    top = np.percentile(voiced[voiced > 1e-4], 95) if np.any(voiced > 1e-4) else 1.0
    open_ = np.clip(voiced / max(top, 1e-6), 0.0, 1.0) ** 0.7
    # Lips closed on a nasal or a stop: plenty of hum, little above it.
    shut = (hum > 0.5 * voiced) & (voiced < 0.45 * top) & (high < 0.25 * low + 1e-6)
    open_[shut] *= 0.15
    # A hiss without voice: teeth together, lips a little apart and drawn back.
    sibilant = (hiss > 1.5 * voiced) & (hiss > 0.05 * top)
    open_[sibilant] = np.minimum(np.maximum(open_[sibilant], 0.2), 0.3)
    ratio = np.log((high + 1e-6) / (low + 1e-6))
    speaking = voiced > 0.15 * top
    if np.any(speaking):
        lo, hi = np.percentile(ratio[speaking], [8, 92])
    else:
        lo, hi = -1.0, 1.0
    wide = np.clip((ratio - lo) / max(hi - lo, 1e-6), 0.0, 1.0)
    wide[sibilant] = 0.85
    # At rest the mouth is neither drawn back nor rounded.
    wide = np.where(speaking | sibilant, wide, 0.5)
    # A little smoothing (a mouth cannot jump in 1/30 s), and the lead.
    kernel = np.array([0.25, 0.5, 0.25])
    open_ = np.convolve(open_, kernel, "same")
    wide = np.convolve(wide, kernel, "same")
    open_ = np.concatenate([open_[LIP_LEAD:], np.zeros(LIP_LEAD)])
    wide = np.concatenate([wide[LIP_LEAD:], np.full(LIP_LEAD, 0.5)])
    digits = lambda v: "".join(str(int(round(float(c) * 9))) for c in np.clip(v, 0.0, 1.0))
    return digits(open_) + "|" + digits(wide)


def write_wav(path: Path, x: np.ndarray) -> None:
    """16-bit mono WAV; Godot imports it QOA-compressed (see the .import
    beside it), which starts playing at once, also in a browser, where an
    Ogg would first be decoded whole on the main thread."""
    from scipy.io import wavfile
    path.parent.mkdir(parents=True, exist_ok=True)
    wavfile.write(str(path), RATE, (x * 32767.0).astype("<i2"))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default="/opt/kokoro")
    ap.add_argument("--only", default="", help="mission/key to render alone")
    ap.add_argument("--mission", default="", help="render one mission's lines only")
    opts = ap.parse_args()
    from kokoro_onnx import Kokoro
    model = Path(opts.model)
    kokoro = Kokoro(str(model / "kokoro-v1.0.onnx"), str(model / "voices-v1.0.bin"))

    jobs = []
    files = sorted(MISSIONS.glob("*.json"))
    later = [MISSIONS / f"{m}.json" for m in LATER_MISSIONS if (MISSIONS / f"{m}.json").exists()]
    first = [p for p in files if p not in later]

    def add(path: Path, narrated: list) -> None:
        for key in narrated:
            body = json.loads(path.read_text(encoding="utf-8")).get("text", {}).get(key, "")
            if body:
                jobs.append((path.stem, "text_" + key, "", body.split("\n\n")[0]))

    def add_lines(path: Path) -> None:
        for key, entry in json.loads(path.read_text(encoding="utf-8")).get("lines", {}).items():
            if key not in LATER_LINES.get(path.stem, []):
                jobs.append((path.stem, key, entry[0], entry[1]))

    for path in first:
        add_lines(path)
        add(path, NARRATED)
    for path in first:
        add(path, LATER_NARRATED)
    for mission, keys in LATER_LINES.items():
        lines = json.loads((MISSIONS / f"{mission}.json").read_text(encoding="utf-8")).get("lines", {})
        for key in keys:
            if key in lines:
                jobs.append((mission, key, lines[key][0], lines[key][1]))
    # A new mission's lines go last, and their seeds by their own place in it,
    # so that neither mission moves the other's.
    seeds = [1000 + i for i in range(len(jobs))]
    for n, path in enumerate(later):
        before = len(jobs)
        add_lines(path)
        add(path, NARRATED + LATER_NARRATED)
        seeds += [5000 + 1000 * n + i for i in range(len(jobs) - before)]

    total = 0.0
    tracks: dict = {}
    for i, (mission, key, speaker, text) in enumerate(jobs):
        if opts.only and opts.only != f"{mission}/{key}":
            continue
        if opts.mission and opts.mission != mission:
            continue
        if speaker not in CAST:
            print(f"no voice cast for '{speaker}', using the narrator", file=sys.stderr)
        x, lips = render(kokoro, speaker, text, seed=seeds[i])
        write_wav(OUT / mission / f"{key}.wav", x)
        tracks.setdefault(mission, {})[key] = lips
        total += x.size / RATE
        print(f"{mission}/{key:<18} {x.size / RATE:5.1f} s  {speaker or 'narrator'}")
    # Lip tracks beside the voices: assets/audio/voice/<mission>/lips.json.
    for mission, keys in tracks.items():
        path = OUT / mission / "lips.json"
        old = json.loads(path.read_text()) if path.exists() else {}
        old.update(keys)
        path.write_text(json.dumps({"rate": LIP_RATE, **{k: v for k, v in sorted(old.items()) if k != "rate"}}, indent=0) + "\n")
    print(f"{total:.0f} s of speech")


if __name__ == "__main__":
    main()
