"""Broom sounds: Hogwarts Legacy .wem -> small 16-bit files for scripts/broom_sounds.
  python -B build_sounds.py <folder with the .wem files> <vgmstream-cli.exe> <out folder>
Loops get their fades baked in: start the next copy LAP seconds before the last one ends."""
import os, subprocess, sys, tempfile, wave, numpy as np
if len(sys.argv) != 4: sys.exit(__doc__)
RAW, VGM, OUT = sys.argv[1:]; os.makedirs(OUT, exist_ok=True); LAP = 1.0; TMP = tempfile.TemporaryDirectory(); SRC = TMP.name
def load(i, rate=48000):
    if not os.path.exists(f"{SRC}/{i}.wav"):
        r = subprocess.run([VGM, "-i", "-o", f"{SRC}/{i}.wav", os.path.join(RAW, f"{i}.wem")], capture_output=True, text=True)
        if r.returncode: sys.exit(f"vgmstream could not read {i}.wem:\n{r.stdout}{r.stderr}")
    w = wave.open(f"{SRC}/{i}.wav"); x = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()).mean(1) / 32768; r = w.getframerate()
    return x if r == rate else np.interp(np.arange(int(len(x) * rate / r)) * r / rate, np.arange(len(x)), x)
def save(name, x, peak=None, rms=None):
    x = x - x.mean()
    if peak: x = x * peak / np.abs(x).max()
    if rms: x = x * rms / np.sqrt((x ** 2).mean())
    x = np.tanh(x * .9) / .9 if np.abs(x).max() > .98 else x
    w = wave.open(f"{OUT}/{name}.wav", "wb"); w.setparams((1, 2, 48000, 0, "NONE", "")); w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()); w.close(); print(name, round(len(x) / 48000, 2), "s", os.path.getsize(f"{OUT}/{name}.wav"))
def tail(x, floor=.004):
    k = np.nonzero(np.abs(x) > floor)[0]; x = x[: min(len(x), k[-1] + 2400)].copy(); n = min(len(x), 2400); x[-n:] *= np.linspace(1, 0, n); return x
def loop(name, ids, rms, sec=9.0):
    n = int(sec * 48000); x = sum(g * load(i)[:n] / np.sqrt((load(i)[:n] ** 2).mean()) for i, g in ids); k = int(LAP * 48000); r = np.sin(np.linspace(0, np.pi / 2, k)); x[:k] *= r; x[-k:] *= r[::-1]; save(name, x, rms=rms)
loop("wind", [(95376617, 1.0)], .16)            # broom_flight, the main rush of air
loop("hiss", [(381571695, 1.0)], .10)           # broom_flight, the high air noise: only heard fast
loop("hum", [(222046856, .6), (11532379, 1.0)], .07)  # quiet hover bed
for n, i in enumerate((69023624, 201419163, 834550242, 943912536), 1): save(f"boost{n}", tail(load(i)), peak=.9)
for n, i in enumerate((524463427, 1029527143, 83932423), 1):                                      # roll: cloth + low motion
    a, b = load(i), load(49588465); m = np.zeros(max(len(a), len(b))); m[:len(a)] += a / np.abs(a).max() * .7; m[:len(b)] += b / np.abs(b).max() * .5; save(f"roll{n}", tail(m), peak=.8)
a, b = load(537753931), load(1012870863); m = np.zeros(max(len(a), len(b))); m[:len(a)] += a * .6; m[:len(b)] += b; save("mount", tail(m), peak=.85)
a, b = load(802519570), load(927926799); m = np.zeros(max(len(a), len(b))); m[:len(a)] += a * .6; m[:len(b)] += b * 1.5; save("dismount", tail(m), peak=.8)
for n, i in enumerate((602297919, 973859855, 1072373224), 1): save(f"turn{n}", tail(load(i)), peak=.8)   # broom_left / right whoosh
for n, i in enumerate((181792848, 260888206, 895934903), 1): save(f"climb{n}", tail(load(i)), peak=.8)   # broom_up / down whoosh
a = load(237795033); b = load(140277022); m = np.zeros(max(len(a), len(b))); m[:len(a)] += a * .8; m[:len(b)] += b * .5; save("bump", tail(m), peak=.9)
save("summon", tail(load(606874062)), peak=.8)   # broom_summon, when he calls it
