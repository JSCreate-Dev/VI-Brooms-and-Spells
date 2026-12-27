"""Makes the two thuds of the impacts, thud_person.wav and thud_vehicle.wav. Nothing from any game is in them: they are worked out here from tones and noise.
  python -B make_thuds.py <out folder>      Needs numpy. The same files come out every time."""
import pathlib, sys, wave
import numpy as np

RATE = 48000
def noise(rng, n, low, high):  # noise between two pitches, in Hz
    f = np.fft.rfft(rng.standard_normal(n)); at = np.fft.rfftfreq(n, 1 / RATE)
    x = np.fft.irfft(f / (1 + (at / high) ** 4) * (at > low), n); return x / np.abs(x).max()
def thump(t, start, end, fall, hold):  # a tone that drops in pitch while it dies away
    return np.sin(2 * np.pi * np.cumsum(end + (start - end) * np.exp(-t / fall)) / RATE) * np.exp(-t / hold)
def save(out, name, x):
    n = int(.03 * RATE); x[:48] *= np.linspace(0, 1, 48); x[-n:] *= np.linspace(1, 0, n); x = np.tanh(1.4 * x / np.abs(x).max()); x *= .89 / np.abs(x).max()
    with wave.open(str(pathlib.Path(out) / f"{name}.wav"), "wb") as w:
        w.setparams((1, 2, RATE, 0, "NONE", "")); w.writeframes(np.round(x * 32767).astype("<i2").tobytes())
def make(out):
    rng = np.random.default_rng(6); t = np.arange(int(.55 * RATE)) / RATE; n = len(t)
    save(out, "thud_person", thump(t, 150, 52, .03, .085) + .5 * noise(rng, n, 60, 700) * np.exp(-t / .035) + .10 * noise(rng, n, 300, 2600) * np.exp(-t / .11))
    t = np.arange(int(1.1 * RATE)) / RATE; n = len(t); ring = sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t / d) for f, a, p, d in ((187, .20, 0, .20), (311, .16, 1, .16), (503, .11, 2, .12), (829, .07, 3, .09), (1370, .04, 4, .06)))
    save(out, "thud_vehicle", 1.1 * thump(t, 120, 38, .05, .17) + .6 * noise(rng, n, 40, 900) * np.exp(-t / .07) + ring + .16 * noise(rng, n, 900, 5000) * np.exp(-t / .16))

if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    make(sys.argv[1])
