"""Short original synthesized foley; no external recordings."""

from pathlib import Path
import sys, wave, math
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS

RATE = 22050
R = np.random.default_rng(67247)


def sample(key, y):
    peak = max(0.001, np.max(abs(y)))
    sig = (y / peak * 0.78 * 32767).astype("<i2")
    with wave.open(str(ASSETS / "audio" / f"{key}.wav"), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", ""))
        f.writeframes(sig.tobytes())


def time(n):
    return np.arange(round(RATE * n)) / RATE


def knock(n, hz, decay):
    t = time(n)
    return np.exp(-t * decay) * (
        np.sin(2 * np.pi * (hz * t + 1.2 * (1 - np.exp(-t * 21))))
        + 0.23 * np.sin(hz * t * 4.12 * np.pi)
    )


def crack(key, n, hz, nclick, noise):
    t = time(n)
    signal = knock(n, hz, 15) * 0.6
    for i in range(nclick):
        u = t - (0 if i == 0 else R.uniform(0.02, n * 0.75))
        v = np.maximum(0, u)
        f = R.uniform(220, 1150)
        signal += (
            (u >= 0)
            * np.exp(-v * R.uniform(36, 95))
            * (np.cos(2 * np.pi * f * v) * 0.28 + R.normal(0, noise, len(t)))
        )
    sample(key, signal)


def pluck(n, f):
    t = time(n)
    return (
        np.minimum(1, t * 200)
        * np.exp(-t * 6.8)
        * (
            np.sin(2 * np.pi * f * t)
            + 0.45 * np.sin(4 * np.pi * f * t + 0.2)
            + 0.3 * np.sin(6 * np.pi * f * t) * np.exp(-t * 5)
        )
    )


def phrase(key, notes):
    end = max(t + d for t, p, d in notes)
    y = np.zeros(round((end + 0.1) * RATE))
    for t, p, d in notes:
        a = pluck(d, 440 * 2 ** ((p - 69) / 12))
        i = round(t * RATE)
        y[i : i + len(a)] += a
    sample(key, y)


def hazzar():
    """Build Jim's two-syllable arcade shout, with two bearers joining on the stressed vowel."""
    t = time(0.61)
    rng = np.random.default_rng(245)
    mix = np.zeros_like(t)
    for delay, pitch, level in ((0, 146, 1), (0.032, 111, 0.31), (0.052, 176, 0.22)):
        u = np.maximum(0, t - delay)
        attack = np.clip((u - 0.012) / 0.022, 0, 1) * np.clip((0.164 - u) / 0.044, 0, 1)
        second = np.clip((u - 0.163) / 0.032, 0, 1) * np.clip((0.54 - u) / 0.135, 0, 1)
        f0 = pitch * np.interp(u, [0, 0.11, 0.165, 0.25, 0.50], [0.83, 0.99, 1.22, 1.33, 0.87])
        phase = np.cumsum(f0) * math.tau / RATE
        blend = np.clip((u - 0.15) / 0.07, 0, 1)
        formants = [
            (475 + 320 * blend, 100, 1),
            (1250 - 120 * blend, 140, 0.64),
            (2650 - 170 * blend, 195, 0.28),
        ]
        voice = np.zeros_like(t)
        for harmonic in range(1, 32):
            hz = f0 * harmonic
            power = sum(
                gain * np.exp(-0.5 * ((hz - centre) / width) ** 2)
                for centre, width, gain in formants
            )
            voice += (power + 0.12 / harmonic) * np.sin(harmonic * phase) / harmonic**0.25
        buzz = np.sin(phase) * np.exp(-(((u - 0.155) / 0.034) ** 2))
        hiss = rng.normal(0, 1, len(t))
        consonant = hiss * (
            0.078 * np.exp(-(((u - 0.026) / 0.016) ** 2))
            + 0.10 * np.exp(-(((u - 0.158) / 0.026) ** 2))
        )
        mix += level * (voice * (attack * 0.49 + second) + 0.09 * buzz + consonant) * (t >= delay)
    # Pushing feet land under the accented syllable.
    stomp = knock(0.16, 66, 24)
    at = round(0.19 * RATE)
    mix[at : at + len(stomp)] += 0.22 * stomp
    sample("hazzar", np.tanh(mix * 0.84))


if __name__ == "__main__":
    for args in [
        ("wood", 0.35, 93, 7, 0.53),
        ("stone", 0.52, 61, 15, 0.48),
        ("tile", 0.37, 160, 10, 0.32),
        ("straw", 0.23, 172, 4, 0.65),
        ("leaf", 0.21, 239, 3, 0.55),
        ("thud", 0.27, 58, 2, 0.2),
        ("foot", 0.12, 58, 2, 0.17),
    ]:
        crack(*args)
    t = time(0.26)
    sample(
        "arrow",
        np.sin(2 * np.pi * (550 * t + 2300 * t * t)) * np.exp(-t * 14) * 0.26
        + R.normal(0, 0.08, len(t)) * np.exp(-t * 12),
    )
    phrase("coin", [(0, 85, 0.20), (0.072, 92, 0.29)])
    phrase("food", [(0, 69, 0.19), (0.08, 76, 0.22)])
    phrase("scatter", [(0, 64, 0.12), (0.06, 67, 0.14)])
    phrase(
        "finish",
        [(0, 62, 0.3), (0.15, 66, 0.3), (0.3, 69, 0.3), (0.46, 74, 0.65), (0.46, 62, 0.65)],
    )
    phrase("end", [(0, 65, 0.36), (0.20, 62, 0.55), (0.20, 50, 0.55)])
    phrase("royal_salute", [(0, 67, .20), (.09, 71, .22), (.20, 74, .30),
                            (.36, 79, .48), (.36, 71, .48), (.64, 86, .55)])
    phrase("checkpoint", [(0, 71, 0.38), (0.13, 78, 0.45), (0.27, 83, 0.6)])
    phrase("boon", [(0, 76, 0.2), (0.065, 83, 0.2), (0.13, 88, 0.3)])
    crack("metal", 0.49, 118, 10, 0.35)
    phrase("sling", [(0, 56, 0.09), (0.035, 68, 0.11)])
    phrase("bowshot", [(0, 81, 0.11), (0.025, 68, 0.12)])
    phrase("firebow", [(0, 83, 0.15), (0.06, 72, 0.17)])
    crack("lob", 0.26, 78, 3, 0.2)
    crack("rockfall", 0.48, 54, 8, 0.55)
    hazzar()
