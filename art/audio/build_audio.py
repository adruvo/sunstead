"""Makes every sound, ambience loop and music piece of the game from numbers. No recording,
no sample pack.

Usage: python art/audio/build_audio.py assets/audio [name ...]
Needs: pip install numpy scipy soundfile
"""

import os
import sys

import numpy as np
import soundfile
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 44100
# D major pentatonic over three octaves, Hz. Score ticks climb this scale.
PENTATONIC = [293.66, 329.63, 369.99, 440.0, 493.88, 587.33, 659.25, 739.99, 880.0, 987.77]


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def noise(rng, length):
    return rng.standard_normal(int(length * RATE))


def band(signal, low, high, order=2):
    if low <= 0:
        sos = butter(order, high, "lowpass", fs=RATE, output="sos")
    elif high >= RATE / 2:
        sos = butter(order, low, "highpass", fs=RATE, output="sos")
    else:
        sos = butter(order, [low, high], "bandpass", fs=RATE, output="sos")
    return sosfilt(sos, signal)


def envelope(length, attack, half):
    t = seconds(length)
    rise = np.clip(t / max(attack, 1e-4), 0, 1)
    return rise * np.exp(-t * np.log(2) / half)


def room(signal, rng, length=1.2, half=0.35, share=0.25):
    tail = noise(rng, length) * np.exp(-seconds(length) * np.log(2) / half)
    tail = band(tail, 200, 6000, 1)
    tail /= np.sqrt(np.sum(tail ** 2))
    wet = fftconvolve(signal, tail)
    dry = np.concatenate([signal, np.zeros(len(wet) - len(signal))])
    return dry + wet * share


def loud(signal, peak):
    return signal / max(np.max(np.abs(signal)), 1e-9) * peak


def fade(signal, inn=0.003, out=0.02):
    a = min(int(inn * RATE), len(signal))
    b = min(int(out * RATE), len(signal))
    signal[:a] *= np.linspace(0, 1, a)
    if b:
        signal[-b:] *= np.linspace(1, 0, b) ** 2
    return signal


def pluck(freq, length, bright=1.0, rng=None):
    """Soft plucked string from decaying harmonics."""
    t = seconds(length)
    out = np.zeros_like(t)
    for k in range(1, 9):
        partial = freq * k * (1 + 0.0007 * k * k)
        out += np.sin(2 * np.pi * partial * t) / k ** (1.6 - 0.4 * bright) * np.exp(-t * (1.2 + k * 1.4))
    out *= np.clip(t / 0.004, 0, 1)
    return out


def bell(freq, length):
    t = seconds(length)
    ratios = [(1.0, 1.0, 1.2), (2.0, 0.5, 1.8), (2.76, 0.35, 2.6), (5.4, 0.2, 4.0), (0.5, 0.3, 0.9)]
    out = np.zeros_like(t)
    for ratio, gain, damp in ratios:
        out += gain * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * damp)
    return out * np.clip(t / 0.002, 0, 1)


def thud(rng, length, low, high, half, body_freq=0.0):
    sig = band(noise(rng, length), low, high, 2) * envelope(length, 0.001, half)
    if body_freq:
        t = seconds(length)
        sig += 0.8 * np.sin(2 * np.pi * body_freq * t * (1 - 0.2 * t)) * envelope(length, 0.001, half * 1.5)
    return sig


def write(path, signal, stereo=False):
    data = np.stack([signal, signal], axis=-1) if stereo else signal
    with soundfile.SoundFile(path, "w", RATE, 2 if stereo else 1, format="OGG", subtype="VORBIS") as out:
        # libsndfile's Vorbis encoder crashes on very large single writes: feed it in blocks.
        block = 8192
        frames = data.astype(np.float32)
        for start in range(0, len(frames), block):
            out.write(frames[start:start + block])


# ---- UI ----

def ui_hover(rng):
    return fade(loud(pluck(1318.5, 0.08, 0.4) * envelope(0.08, 0.001, 0.02), 0.18))


def ui_click(rng):
    return fade(loud(room(thud(rng, 0.06, 1500, 6000, 0.008) + pluck(987.8, 0.06, 0.5) * 0.4, rng, 0.3, 0.08, 0.1), 0.4))


def ui_confirm(rng):
    sig = pluck(587.33, 0.5, 0.8)
    sig[int(0.07 * RATE):] += pluck(880.0, 0.5 - 0.07, 0.8)[: len(sig) - int(0.07 * RATE)]
    return fade(loud(room(sig, rng, 0.8, 0.2, 0.2), 0.45))


def ui_back(rng):
    sig = pluck(659.25, 0.35, 0.6)
    sig[int(0.06 * RATE):] += pluck(440.0, 0.35 - 0.06, 0.6)[: len(sig) - int(0.06 * RATE)]
    return fade(loud(room(sig, rng, 0.6, 0.15, 0.15), 0.38))


def ui_error(rng):
    t = seconds(0.22)
    sig = np.sin(2 * np.pi * 180 * t) * envelope(0.22, 0.002, 0.05) + thud(rng, 0.22, 200, 900, 0.03)
    return fade(loud(sig, 0.4))


# ---- Building ----

def cursor_step(rng):
    return fade(loud(thud(rng, 0.05, 2500, 8000, 0.005), 0.08))


def card_pick(rng):
    sig = band(noise(rng, 0.18), 1800, 9000, 2) * envelope(0.18, 0.01, 0.04)
    return fade(loud(sig + pluck(784.0, 0.18, 0.3) * 0.25, 0.32))


def rotate(rng):
    sig = thud(rng, 0.12, 900, 4000, 0.015) + thud(rng, 0.12, 400, 1500, 0.03) * 0.5
    return fade(loud(room(sig, rng, 0.4, 0.08, 0.12), 0.42))


def place_timber(rng):
    sig = thud(rng, 0.5, 120, 1600, 0.06, body_freq=110)
    sig[int(0.05 * RATE):] += thud(rng, 0.45, 300, 2500, 0.04)[: len(sig) - int(0.05 * RATE)] * 0.4
    return fade(loud(room(sig, rng, 0.8, 0.2, 0.25), 0.7))


def place_stone(rng):
    sig = thud(rng, 0.55, 80, 2200, 0.05, body_freq=72)
    sig += band(noise(rng, 0.55), 2500, 9000, 2) * envelope(0.55, 0.002, 0.03) * 0.3
    return fade(loud(room(sig, rng, 0.9, 0.22, 0.25), 0.75))


def place_earth(rng):
    sig = band(noise(rng, 0.6), 60, 900, 2) * envelope(0.6, 0.01, 0.12)
    sig += band(noise(rng, 0.6), 1500, 6000, 2) * envelope(0.6, 0.03, 0.08) * 0.3
    return fade(loud(room(sig, rng, 0.6, 0.12, 0.15), 0.6))


def place_cloth(rng):
    sig = band(noise(rng, 0.45), 600, 5000, 2) * envelope(0.45, 0.02, 0.08)
    sig += thud(rng, 0.45, 200, 1200, 0.04, body_freq=160) * 0.6
    return fade(loud(room(sig, rng, 0.6, 0.12, 0.15), 0.55))


def place_leaves(rng):
    rustle = band(noise(rng, 0.8), 1200, 8000, 2)
    rustle *= envelope(0.8, 0.05, 0.18) * (0.6 + 0.4 * np.abs(np.sin(seconds(0.8) * 40)))
    sig = rustle + thud(rng, 0.8, 100, 800, 0.05, body_freq=95) * 0.7
    return fade(loud(room(sig, rng, 0.7, 0.15, 0.15), 0.6))


def buzz(rng, length, freq):
    """A warm swarm hum: a few detuned buzzing voices that swell and fade."""
    t = seconds(length)
    out = np.zeros_like(t)
    for voice in range(4):
        f = freq * (1 + 0.03 * (voice - 1.5)) * (1 + 0.01 * np.sin(2 * np.pi * (5 + voice) * t))
        phase = np.cumsum(2 * np.pi * f / RATE)
        out += np.sign(np.sin(phase)) * 0.25 + np.sin(phase * 2) * 0.15
    out = band(out, 180, 2400, 2) * (0.55 + 0.45 * np.sin(2 * np.pi * 7 * t) ** 2)
    return out * envelope(length, length * 0.25, length * 0.3)


def place_hives(rng):
    sig = thud(rng, 0.9, 150, 1800, 0.05, body_freq=130)
    hum = buzz(rng, 0.9, 210.0)
    sig[int(0.08 * RATE):] += hum[: len(sig) - int(0.08 * RATE)] * 0.45
    return fade(loud(room(sig, rng, 0.8, 0.18, 0.2), 0.62))


def place_glass(rng):
    sig = thud(rng, 0.9, 100, 1400, 0.05, body_freq=100) * 0.8
    for i, freq in enumerate([2093.0, 2637.0, 3136.0]):
        start = int((0.05 + 0.06 * i) * RATE)
        chime = bell(freq, 0.9 - 0.06 * i) * 0.12
        sig[start:start + len(chime)] += chime[: len(sig) - start]
    return fade(loud(room(sig, rng, 1.0, 0.25, 0.25), 0.62))


def place_ice(rng):
    """Boots in snow, a stone thud, then sawn ice blocks knocking together."""
    length = 1.1
    crunch = band(noise(rng, length), 900, 7000, 2)
    grains = (rng.random(int(length * RATE)) > 0.985).astype(float)
    crunch *= band(grains, 0, 3000, 1) * 6.0 + 0.2
    crunch *= envelope(length, 0.01, 0.09)
    sig = crunch * 0.5 + thud(rng, length, 90, 1500, 0.05, body_freq=85) * 0.8
    for i, freq in enumerate([2349.3, 2793.8, 3520.0]):
        start = int((0.12 + 0.09 * i) * RATE)
        clink = bell(freq, 0.5) * np.exp(-seconds(0.5) * 9) * (0.22 - 0.04 * i)
        sig[start:start + len(clink)] += clink[: len(sig) - start]
    return fade(loud(room(sig, rng, 1.0, 0.22, 0.22), 0.62))


def invalid(rng):
    sig = thud(rng, 0.14, 300, 1500, 0.02, body_freq=150)
    return fade(loud(sig, 0.35))


def score_tick(index):
    def make(rng):
        sig = pluck(PENTATONIC[index], 0.9, 1.0) + 0.35 * bell(PENTATONIC[index] * 2, 0.9) * 0.5
        return fade(loud(room(sig, rng, 1.2, 0.3, 0.25), 0.45))
    return make


def loss(rng):
    t = seconds(0.6)
    sig = pluck(220.0, 0.6, 0.3) * 0.8 + pluck(207.65, 0.6, 0.3) * 0.6
    sig *= np.exp(-t * 2)
    return fade(loud(room(sig, rng, 0.8, 0.2, 0.2), 0.42))


def week_bell(rng):
    sig = np.zeros(int(3.5 * RATE))
    for i, freq in enumerate([587.33, 739.99, 880.0, 1174.66]):
        start = int(i * 0.14 * RATE)
        ring = bell(freq, 3.5 - i * 0.14) * (0.9 - i * 0.12)
        sig[start:start + len(ring)] += ring[: len(sig) - start]
    return fade(loud(room(sig, rng, 2.0, 0.6, 0.3), 0.6), out=0.4)


def pack_open(rng):
    sig = band(noise(rng, 0.9), 1500, 9000, 2) * envelope(0.9, 0.04, 0.12) * 0.6
    for i, freq in enumerate([880.0, 1174.66, 1479.98]):
        start = int((0.08 + i * 0.07) * RATE)
        chime = bell(freq, 0.9) * 0.35
        sig[start:] += chime[: len(sig) - start]
    return fade(loud(room(sig, rng, 1.0, 0.25, 0.2), 0.5), out=0.2)


def undo(rng):
    sig = band(noise(rng, 0.35), 500, 5000, 2) * np.linspace(1, 0.0, int(0.35 * RATE)) ** 2
    t = seconds(0.35)
    sig += 0.4 * np.sin(2 * np.pi * (600 - 500 * t) * t) * np.exp(-t * 8)
    return fade(loud(sig, 0.4))


def timelapse_start(rng):
    length = 1.6
    sig = band(noise(rng, length), 300, 4000, 2) * np.linspace(0, 1, int(length * RATE)) ** 2
    sig += pluck(587.33, length, 0.6) * 0.3
    return fade(loud(room(sig, rng, 1.5, 0.4, 0.3), 0.45), out=0.3)


def timelapse_end(rng):
    sig = pluck(440.0, 1.6, 0.8) + pluck(587.33, 1.6, 0.8) * 0.7 + bell(1174.66, 1.6) * 0.2
    return fade(loud(room(sig, rng, 1.5, 0.4, 0.3), 0.45), out=0.4)


def season_end(rng):
    sig = np.zeros(int(4.5 * RATE))
    for i, freq in enumerate([293.66, 369.99, 440.0, 587.33, 739.99, 880.0]):
        start = int(i * 0.18 * RATE)
        note = pluck(freq, 4.5 - i * 0.18, 0.9) + bell(freq * 2, 4.5 - i * 0.18) * 0.15
        sig[start:start + len(note)] += note[: len(sig) - start]
    return fade(loud(room(sig, rng, 2.5, 0.7, 0.35), 0.6), out=0.6)


# ---- Ambience (loops: the end flows into the start) ----

def seamless(signal, overlap):
    n = int(overlap * RATE)
    head = signal[:n].copy()
    body = signal[n:].copy()
    ramp = np.linspace(0, 1, n)
    body[-n:] = body[-n:] * (1 - ramp) + head * ramp
    return body


def amb_sea(rng):
    length = 24.0
    t = seconds(length + 3)
    swell = 0.55 + 0.45 * np.sin(2 * np.pi * t / 6.0) ** 2
    wash = band(noise(rng, length + 3), 150, 2500, 2) * swell
    hiss = band(noise(rng, length + 3), 3000, 12000, 1) * swell ** 3 * 0.25
    return loud(seamless(wash + hiss, 3.0), 0.5)


def amb_wind(rng):
    length = 20.0
    t = seconds(length + 3)
    gust = 0.5 + 0.5 * np.sin(2 * np.pi * t / 7.0 + np.sin(2 * np.pi * t / 3.1))
    sig = band(noise(rng, length + 3), 200, 1200, 2) * gust
    return loud(seamless(sig, 3.0), 0.4)


def chirp(rng, start_freq, end_freq, length):
    t = seconds(length)
    freq = np.linspace(start_freq, end_freq, len(t))
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return np.sin(phase) * np.sin(np.pi * t / length) ** 2


def amb_birds(rng):
    length = 18.0
    sig = np.zeros(int((length + 2) * RATE))
    at = 0.4
    while at < length:
        base = rng.uniform(2400, 4200)
        for k in range(int(rng.integers(2, 5))):
            note = chirp(rng, base * rng.uniform(0.9, 1.2), base * rng.uniform(1.1, 1.5), rng.uniform(0.05, 0.12))
            start = int((at + k * 0.13) * RATE)
            sig[start:start + len(note)] += note * rng.uniform(0.3, 0.8)
        at += rng.uniform(0.8, 2.6)
    sig = room(sig, rng, 1.0, 0.25, 0.3)[: len(sig)]
    return loud(seamless(sig, 2.0), 0.3)


def amb_crickets(rng):
    length = 12.0
    t = seconds(length + 2)
    carrier = np.sin(2 * np.pi * 4300 * t)
    pulses = (np.sin(2 * np.pi * 28 * t) > 0.3).astype(float) * (np.sin(2 * np.pi * 0.7 * t) > -0.2)
    sig = carrier * pulses * 0.5 + band(noise(rng, length + 2), 4000, 6000, 2) * pulses * 0.1
    return loud(seamless(sig, 2.0), 0.22)


# ---- Music ----

CHORDS = {
    "D": [146.83, 220.0, 293.66, 369.99],
    "Bm": [123.47, 185.0, 246.94, 293.66],
    "G": [98.0, 196.0, 246.94, 293.66],
    "A": [110.0, 164.81, 220.0, 277.18],
    "Em": [82.41, 164.81, 196.0, 246.94],
    "F#m": [92.5, 185.0, 220.0, 277.18],
}


def pad(freqs, length):
    t = seconds(length)
    sig = np.zeros_like(t)
    for f in freqs:
        for detune in (-0.12, 0.0, 0.11):
            sig += np.sin(2 * np.pi * (f + detune) * t) + 0.3 * np.sin(2 * np.pi * 2 * (f + detune) * t)
    shape = np.minimum(np.clip(t / 1.2, 0, 1), np.clip((length - t) / 1.2, 0, 1))
    return sig * shape


def piece(rng, progression, beats_per_chord, tempo, melody_density, length_bars):
    beat = 60.0 / tempo
    chord_len = beats_per_chord * beat
    total = len(progression) * chord_len * length_bars
    sig = np.zeros(int((total + 6) * RATE))
    at = 0.0
    melody_note = 4
    for _bar in range(length_bars):
        for name in progression:
            freqs = CHORDS[name]
            pad_part = pad(freqs[1:], chord_len + 1.0) * 0.035
            start = int(at * RATE)
            sig[start:start + len(pad_part)] += pad_part
            bass = pluck(freqs[0], chord_len, 0.3) * 0.5
            sig[start:start + len(bass)] += bass
            steps = beats_per_chord * 2
            for step in range(steps):
                if rng.random() > melody_density and step % 2 == 1:
                    continue
                when = at + step * beat / 2 + rng.normal(0, 0.006)
                if step % 2 == 0:
                    note_freq = freqs[1 + (step // 2) % 3] * 2
                    gain = 0.22
                else:
                    melody_note = int(np.clip(melody_note + rng.choice([-2, -1, 1, 2]), 0, len(PENTATONIC) - 1))
                    note_freq = PENTATONIC[melody_note]
                    gain = 0.3
                note = pluck(note_freq, 2.2, 0.7) * gain * rng.uniform(0.8, 1.0)
                begin = int(max(when, 0) * RATE)
                sig[begin:begin + len(note)] += note[: max(len(sig) - begin, 0)]
            at += chord_len
    sig = room(sig, rng, 3.0, 0.8, 0.35)
    loop_end = int(total * RATE)
    body = sig[:loop_end].copy()
    tail = sig[loop_end:]
    body[: len(tail)] += tail[: loop_end]
    body = band(body, 40, 12000, 1)
    return loud(body, 0.55)


def music_menu(rng):
    return piece(rng, ["D", "Bm", "G", "A"], 4, 64, 0.35, 4)


def music_island(rng):
    return piece(rng, ["D", "G", "Bm", "A", "G", "D", "Em", "A"], 4, 70, 0.5, 3)


def music_end(rng):
    return piece(rng, ["G", "D", "Em", "A"], 4, 60, 0.6, 2)


def music_finale(rng):
    """The campaign's end: slower, with a bell on every chord, like the year turning."""
    progression = ["G", "D", "Bm", "A", "G", "Em", "A", "D"]
    body = piece(rng, progression, 4, 54, 0.4, 2)
    chord_len = 4 * 60.0 / 54
    for i, name in enumerate(progression * 2):
        start = int(i * chord_len * RATE)
        ring = bell(CHORDS[name][2] * 2, 4.0) * 0.06
        end = min(len(body), start + len(ring))
        body[start:end] += ring[: end - start]
    return loud(body, 0.55)


SOUNDS = {
    "ui_hover": ui_hover, "ui_click": ui_click, "ui_confirm": ui_confirm, "ui_back": ui_back, "ui_error": ui_error,
    "cursor_step": cursor_step, "card_pick": card_pick, "rotate": rotate,
    "place_timber": place_timber, "place_stone": place_stone, "place_earth": place_earth,
    "place_cloth": place_cloth, "place_leaves": place_leaves, "place_hives": place_hives,
    "place_glass": place_glass, "place_ice": place_ice, "invalid": invalid, "loss": loss,
    "week_bell": week_bell, "pack_open": pack_open, "undo": undo,
    "timelapse_start": timelapse_start, "timelapse_end": timelapse_end, "season_end": season_end,
}
for _i in range(len(PENTATONIC)):
    SOUNDS["score_%d" % _i] = score_tick(_i)
LOOPS = {"amb_sea": amb_sea, "amb_wind": amb_wind, "amb_birds": amb_birds, "amb_crickets": amb_crickets,
         "music_menu": music_menu, "music_island": music_island, "music_end": music_end,
         "music_finale": music_finale}


def main():
    folder = sys.argv[1]
    wanted = set(sys.argv[2:])
    os.makedirs(folder, exist_ok=True)
    for index, (name, maker) in enumerate(sorted({**SOUNDS, **LOOPS}.items())):
        if wanted and name not in wanted:
            continue
        signal = maker(np.random.default_rng(1000 + index))
        write(os.path.join(folder, name + ".ogg"), signal, stereo=name.startswith("music"))
        print("wrote", name, "%.1f s" % (len(signal) / RATE))


if __name__ == "__main__":
    main()
