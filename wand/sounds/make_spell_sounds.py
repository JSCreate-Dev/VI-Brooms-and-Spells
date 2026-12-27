"""Makes the wand's 22 spell sounds from Hogwarts Legacy's own .wem files, in one go, and the two thuds of make_thuds.py.
  python -B make_spell_sounds.py <folder with the .wem files> <vgmstream-cli.exe> <out folder>
Tested with vgmstream r2168. Needs numpy. The .wem files are named by their number in the game, hogwarts/get_exports.py puts them in wand/sounds-raw.
Volumes and pitches are the ones stored in the game's sound banks. Its filters and reverb are left out."""
import pathlib, struct, subprocess, sys, tempfile, wave
from fractions import Fraction
import numpy as np
import make_thuds

if len(sys.argv) != 4: sys.exit(__doc__)
SRC, VGM, OUT = (pathlib.Path(a).absolute() for a in sys.argv[1:])
SINGLE = {"levioso_cast": 732979108, "incendio_cast": 181660519, "avada_cast": 103138721,
          "levioso_voice_male": 455442874, "levioso_voice_female": 301011636, "accio_voice_male": 205778943, "accio_voice_female": 303716290,
          "incendio_voice_male": 568365, "incendio_voice_female": 215744034, "avada_voice_male": 182146225, "avada_voice_female": 736125742}
QUIETER = {"accio_impact": 312492150}  # goes over the limit when it is unpacked, so it is lowered to -1 dB
# number, volume in dB, pitch in cents, times played (0 = loops in the game: the mix lasts one round of it)
MIX = {"levioso_impact": [(904460540, -3, 0, 1), (989064409, -11, 0, 1)],
       "levioso_float": [(918138143, -11, 0, 0), (286276530, -11, -1540, 5), (388867821, 5, 530, 1), (189330779, -4, 0, 1)],
       "accio_cast": [(57288145, 3, 0, 1), (191568608, -1, -200, 0)],
       "accio_pull": [(191568608, -1, -200, 0), (822965350, -1, 0, 1), (119900829, 6, -80, 1)],
       "incendio_impact": [(592061952, 10, 0, 1), (391797896, -5, -401, 1), (391797896, -7, -98, 1)]}  # the game picks a random pitch for the last two, this is one pick
CUT = {"accio_cast": (1.6, .5), "levioso_float": (6.0, .8), "accio_pull": (1.5, .5)}  # seconds kept, seconds of fade at the end
MONO = {"wingardium_start": (902728312, None, .01, .2), "wingardium_hold": (325127498, None, .3, .3),  # number, seconds kept, fade in, fade out
        "incendio_hold": (945029874, None, .3, .3), "incendio_end": (121509908, 2.5, .02, .8)}

def resample(x, up, down):  # to another rate or pitch: a low-pass filter (windowed sinc) read off at the new times
    m = max(up, down); half = 10 * m; h = np.sinc(np.arange(-half, half + 1) / m) * np.kaiser(2 * half + 1, 5.0); h *= up / h.sum()
    n = -(-len(x) * up // down); at = np.arange(n) * down + half; first = np.maximum(-(-(at - 2 * half) // up), 0); out = np.zeros((n, x.shape[1]))
    for k in range(2 * half // up + 2):
        i = first + k; j = at - i * up; ok = (j >= 0) & (i < len(x)); out[ok] += h[j[ok]][:, None] * x[i[ok]]
    return out

def unpack(number, *how):
    f = SRC / f"{number}.wem"
    if not f.is_file(): sys.exit(f"not found: {f}")
    out = TMP / f"{number}{''.join(how)}.wav"
    if not out.exists():
        r = subprocess.run([str(VGM), "-i", *how, "-o", str(out), str(f)], capture_output=True, text=True)
        if r.returncode: sys.exit(f"vgmstream could not read {f.name}:\n{r.stdout}{r.stderr}")
    return out

def read(path):  # .wav, 16 bit or 32 bit float -> samples, rate
    b = path.read_bytes(); at = 12
    while at + 8 <= len(b):
        n = struct.unpack_from("<I", b, at + 4)[0]
        if b[at:at + 4] == b"fmt ": _, ch, rate, _, _, bits = struct.unpack_from("<HHIIHH", b, at + 8)
        if b[at:at + 4] == b"data": return np.frombuffer(b[at + 8:at + 8 + n], "<f4" if bits == 32 else "<i2").reshape(-1, ch).astype(float), rate
        at += 8 + n + n % 2

def loud(number): return read(unpack(number, "-W", "4"))  # float, so nothing is cut off at the limit
def save(name, a, rate):
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setparams((a.shape[1], 2, rate, 0, "NONE", "")); w.writeframes(np.round(a).astype("<i2").tobytes())
def fade_out(a, n): a[-n:] *= np.linspace(1, 0, n)[:, None]; return a
def to_minus_1_db(a): return a * 10 ** (-1 / 20) / np.abs(a).max()

def mix(layers):
    parts = []
    for number, db, cents, times in layers:
        a, rate = loud(number); f = Fraction(48000 / (rate * 2 ** (cents / 1200))).limit_denominator(2000)
        if f != 1: a = resample(a, f.numerator, f.denominator)
        if a.shape[1] == 1: a = np.repeat(a, 2, 1) / np.sqrt(2)
        parts.append((a * 10 ** (db / 20), times))
    n = next((len(a) for a, t in parts if t == 0), max(len(a) for a, _ in parts)); out = np.zeros((n, 2))
    for a, times in parts:
        a = np.tile(a, (max(times, 1), 1))[:n]; out[:len(a)] += a
    return np.round(to_minus_1_db(out) * 32767)

OUT.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as t:
    TMP = pathlib.Path(t)
    for name, number in SINGLE.items(): save(name, *read(unpack(number)))
    for name, number in QUIETER.items(): a, rate = loud(number); save(name, to_minus_1_db(a) * 32767, rate)
    for name, layers in MIX.items():
        a = mix(layers)
        if name in CUT: keep, fade = CUT[name]; a = fade_out(a[:int(keep * 48000)], int(fade * 48000))
        save(name, a, 48000)
    a, rate = read(unpack(945029874)); save("incendio_fire", fade_out(a[:int(4.5 * rate)], int(.6 * rate)), rate)
    for name, (number, keep, start, end) in MONO.items():
        a, rate = read(unpack(number)); a = a.mean(1, keepdims=True) / 32768; a = a[:int(keep * rate)] if keep else a; n = int(start * rate)
        a[:n] *= np.linspace(0, 1, n)[:, None]; a = fade_out(a, int(end * rate)); save(name, a / max(1, np.abs(a).max() / .95) * 32767, rate)
make_thuds.make(OUT)
print(len(list(OUT.glob("*.wav"))), "sounds in", OUT)
