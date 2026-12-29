"""The wand in GTA's weapon wheel and in GTA's weapon display at the top right (two pictures: GTA keeps a second, mirrored one for the weapon in the hand): your own Hogwarts Elder Wand, drawn the way GTA draws its icons, in the place of the flashlight's picture.
  python -B build_icon.py <SK_ElderWand.psk> <T_ElderWand_D.png> <stream_texture.py> <GTA VI folder> <out folder>
Writes <out>/wand_icon.png, <out>/wand_hand.png, <out>/hl_wand_icon.dgtex and <out>/hl_wand_hand.dgtex (the two .dgtex go to mods/textures). GTA's folder is only read. Needs numpy and Pillow.
Every flashlight in the game shows the wand while that file is there; without the file GTA's own picture is back."""
import sys, struct, pathlib, subprocess, hashlib; sys.dont_write_bytecode = True
import numpy as np
from PIL import Image, ImageFilter
KEY = 0xC4BD3E5E103C3920  # weaponspec_tool_flashlight_default, 256x256, in data/ttdb/ui/ttdb_ui.ttpf
HAND = 0xC1D522E6F7867F75 # weaponspec_tool_flashlight_default_active, 512x64, same file: the weapon in the hand, at the top right, pointing left
S = 8; N = 256            # drawn 8 times as large
X0, X1, MIDDLE = 28, 234, 127.5  # where GTA's own flashlight lies in its picture

def psk(path):
    d = path.read_bytes(); at = 0; c = {}
    while at + 32 <= len(d):
        name = d[at:at + 20].split(b"\0")[0].decode(); size, n = struct.unpack_from("<ii", d, at + 24); c[name] = (size, n, d[at + 32:at + 32 + size * n]); at += 32 + size * n
    s, n, w = c["VTXW0000"]; w = np.frombuffer(w, np.uint8).reshape(n, s); pi = w[:, :4].copy().view("<u4")[:, 0]
    p = np.frombuffer(c["PNTS0000"][2], "<f4").reshape(-1, 3)[pi].astype(float); uv = w[:, 4:12].copy().view("<f4").astype(float)
    s, n, f = c["FACE0000"]; f = np.frombuffer(f, np.uint8).reshape(n, s)[:, :6].copy().view("<u2").astype(int)
    k = np.unique(np.round(p, 4), axis=0, return_inverse=True)[1].reshape(-1); flat = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); nm = np.zeros((k.max() + 1, 3))
    for i in range(3): np.add.at(nm, k[f[:, i]], flat)
    nm = nm[k]; nm /= np.maximum(np.linalg.norm(nm, axis=1, keepdims=True), 1e-12)
    if ((p - p.mean(0)) * nm).sum() < 0: nm = -nm
    return p, uv, f, nm

def lay(p, nm):  # longest side across, handle left, tip right
    c = p - p.mean(0); q = np.linalg.svd(c, full_matrices=False)[2]
    if np.linalg.det(q) < 0: q[2] *= -1
    a, b = c @ q.T, nm @ q.T
    thick = lambda m: np.ptp(a[m, 1]) + np.ptp(a[m, 2]); lo, hi = np.quantile(a[:, 0], (.0, 1.)); w = hi - lo
    if thick(a[:, 0] > hi - .3 * w) > thick(a[:, 0] < lo + .3 * w): a[:, :2] *= -1; b[:, :2] *= -1
    return a, b

def draw(p, uv, f, nm, tex):
    n = N * S; k = (X1 - X0) * S / np.ptp(p[:, 0]); x = (p[:, 0] - p[:, 0].min()) * k + X0 * S; y = MIDDLE * S - (p[:, 1] - (p[:, 1].max() + p[:, 1].min()) / 2) * k * THICK; z = p[:, 2]
    Z = np.full((n, n), -1e9); C = np.zeros((n, n, 3)); M = np.zeros((n, n, 3)); th, tw = tex.shape[:2]
    for t in f:
        X, Y = x[t], y[t]; a, b = max(int(X.min()), 0), min(int(X.max()) + 2, n); c, d = max(int(Y.min()), 0), min(int(Y.max()) + 2, n); den = (Y[1] - Y[2]) * (X[0] - X[2]) + (X[2] - X[1]) * (Y[0] - Y[2])
        if abs(den) < 1e-9 or a >= b or c >= d: continue
        gx, gy = np.meshgrid(np.arange(a, b) + .5, np.arange(c, d) + .5); u = ((Y[1] - Y[2]) * (gx - X[2]) + (X[2] - X[1]) * (gy - Y[2])) / den; v = ((Y[2] - Y[0]) * (gx - X[2]) + (X[0] - X[2]) * (gy - Y[2])) / den; w = 1 - u - v
        zz = u * z[t[0]] + v * z[t[1]] + w * z[t[2]]; m = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6) & (zz > Z[c:d, a:b])
        if not m.any(): continue
        e = np.stack([u[m], v[m], w[m]], 1); Z[c:d, a:b][m] = zz[m]; q = e @ uv[t]; C[c:d, a:b][m] = tex[np.clip((q[:, 1] % 1 * th).astype(int), 0, th - 1), np.clip((q[:, 0] % 1 * tw).astype(int), 0, tw - 1)]; M[c:d, a:b][m] = e @ nm[t]
    return Z > -1e8, C, M

def grow(m, r): # r in pixels of the finished picture
    return np.asarray(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r * S / 2)), float) / 255
def small(a): return a.reshape(N, S, N, S, -1).mean((1, 3))

THICK = 1.9  # a wand is thinner than a flashlight: a little stouter, so it can be read at 90 pixels
def picture(shape, colour, left=False):
    p, uv, f, nm = psk(shape); p, nm = lay(p, nm)
    if left: p, nm = p * [-1, 1, -1], nm * [-1, 1, -1] # turned round: tip left, handle right, still seen from its lit side
    tex = np.asarray(Image.open(colour).convert("RGB").resize((1024, 1024), Image.BOX), float) / 255
    on, C, M = draw(p, uv, f, nm, tex); M /= np.maximum(np.linalg.norm(M, axis=2, keepdims=True), 1e-9)
    light = np.array([-.25, .72, .65]); light /= np.linalg.norm(light); face = np.clip(M @ light, 0, 1)
    L = C @ [.2126, .7152, .0722]; lo, hi = np.quantile(L[on], (.03, .97)); L = np.clip((L - lo) / (hi - lo), 0, 1); tone = .17 + .34 * face + .30 * face * L + .12 * L  # its own relief and grain in GTA's greys
    step = np.round(tone * 9) / 9; tone = .55 * step + .45 * tone  # drawn, not photographed: a few flat steps
    rgb = tone[..., None] * np.array([1.05, .99, .93]) + (np.clip(M[..., 1] * .9 + M[..., 2] * .35, 0, 1) ** 9)[..., None] * .50  # shine along the top
    edge = on & ~(grow(on, 1.9) > .95); rgb = np.where((edge & (M[..., 1] > .55))[..., None], rgb * .2 + np.array([.93, .93, .74]) * .8, rgb); rgb = np.where((edge & (M[..., 1] < -.55))[..., None], rgb * .2 + np.array([.78, .40, .74]) * .8, rgb)
    line = grow(on, 3.6) > .06; a = np.where(line, 1., 0.); rgb = np.where(on[..., None], rgb, np.array([.02, .015, .03]))
    al = small(a[..., None])[..., 0]; col = small(rgb * a[..., None]) / np.maximum(al, 1e-6)[..., None]
    sh = np.roll(al, 5, 0); sh = np.asarray(Image.fromarray((sh * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(4)), float) / 255 * .55  # GTA's soft shadow below
    A = al + sh * (1 - al); out = (col * al[..., None] + np.array([.10, .05, .13]) * (sh * (1 - al))[..., None]) / np.maximum(A, 1e-6)[..., None]
    return Image.fromarray((np.dstack([out, A]).clip(0, 1) * 255).round().astype("uint8"), "RGBA")

if __name__ == "__main__":
    if len(sys.argv) != 6: sys.exit(__doc__)
    shape, colour, tool, gta, out = map(pathlib.Path, sys.argv[1:]); out.mkdir(parents=True, exist_ok=True)
    picture(shape, colour).save(out / "wand_icon.png")
    N, S, X0, X1, MIDDLE, THICK = 512, 6, 191, 505, 31, 2.1; picture(shape, colour, True).crop((0, 0, 512, 64)).save(out / "wand_hand.png") # GTA's flashlight there: 298 to 505 across, 12 to 50 down
    for key, png, tex in ((KEY, "wand_icon.png", "hl_wand_icon.dgtex"), (HAND, "wand_hand.png", "hl_wand_hand.dgtex")):
        r = subprocess.run([sys.executable, "-I", "-B", str(tool), "replace", "--pool", str(gta / "data/ttdb/ui/ttdb_ui.ttpf"), "--key", f"0x{key:016X}", "--png", str(out / png), "--out", str(out / tex)], capture_output=True, text=True)
        if r.returncode: sys.exit(r.stdout + r.stderr)
    for f in ("wand_icon.png", "wand_hand.png", "hl_wand_icon.dgtex", "hl_wand_hand.dgtex"): print(f, (out / f).stat().st_size, hashlib.sha256((out / f).read_bytes()).hexdigest())
