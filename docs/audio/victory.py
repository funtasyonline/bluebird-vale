"""Render the three C trumpets in bars 5–6 (through beat 2) of Mendelssohn's
Hochzeitsmarsch, Op. 61, from the Breitkopf & Härtel orchestral edition.
Source score, page 1, staff marked '3 Trombe in C':
https://s9.imslp.org/files/imglnks/usimg/2/2d/IMSLP86146-PMLP18079-Mendelssohn_Op61_Wedding_March.pdf

The first five bars of this engraving include the opening rests. The slash
and 3 on the last beat of bar 5 repeat the chord in eighth-note triplets.
The tempo, articulation, synthesized timbre and room are for this game.
Run with Python 3 and NumPy. No recorded samples or other parts are used.
"""
from pathlib import Path
import wave
import numpy as np

RATE = 44100
BEAT = 60 / 168
DURATION = 6 * BEAT + .24
OUT = Path(__file__).resolve().parents[2] / "assets/audio/victory.wav"
rng = np.random.default_rng(61)


def trumpet(midi, length, intensity):
    """Tongued attack, with more upper partials at the peak of each breath."""
    t = np.arange(round((length + .065) * RATE)) / RATE
    f = 440 * 2 ** ((midi - 69) / 12)
    pitch = 1 - .032 * np.exp(-125 * t) + .0014 * np.sin(33 * t)
    phase = 2 * np.pi * np.cumsum(f * pitch) / RATE
    breath = (1 - np.exp(-220 * t)) ** 2 * np.exp(-.35 * t)
    breath *= np.exp(-73 * np.maximum(0, t - length))
    brilliance = (.72 + .28 * np.exp(-24 * t)) * intensity * breath
    voice = np.zeros_like(t)
    for n, level in enumerate([.76, 1., .87, .61, .41, .28, .22, .17, .12, .09, .06, .04], 1):
        voice += level * brilliance ** ((n - 1) * .22) * np.sin(n * phase + n * n * .044)
    return voice * breath * intensity


def render():
    dry = np.zeros((round(DURATION * RATE), 2))
    # Each onset is in eighth-note triplets (one third of a beat).
    for start, beats in [(0, 3), (3, 1), (4, 1), (5, 1), (6, 3), (9, 1), (10, 1), (11, 1), (12, 6)]:
        chord = (60, 64, 67) if start < 12 else (60, 64, 72)
        for part, note in enumerate(chord):
            offset = round((start * BEAT / 3 + rng.uniform(0, .008)) * RATE)
            sample = trumpet(note, beats * BEAT / 3 - .039, .75 + start / 48)
            pan = (.32, .69, .5)[part]
            dry[offset:offset + len(sample)] += sample[:, None] * np.sqrt([1 - pan, pan])
    hall = dry.copy()
    for channel in range(2):
        for delay in rng.uniform(.021, .318, 64):
            lag = round(delay * RATE)
            hall[lag:, channel] += dry[:-lag, channel] * .11 * np.exp(-delay * 12)
    hall[-4410:] *= np.linspace(1, 0, 4410)[:, None]
    with wave.open(str(OUT), "wb") as audio:
        audio.setparams((2, 2, RATE, 0, "NONE", "PCM"))
        audio.writeframes(np.rint(hall * (26500 / np.abs(hall).max())).astype("<i2").tobytes())


if __name__ == "__main__":
    render()
