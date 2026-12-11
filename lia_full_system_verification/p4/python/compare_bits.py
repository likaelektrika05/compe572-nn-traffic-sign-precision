"""
Compare 16 / 8 / 4-bit versions on every saturation version of the test photo.

Writes:
  results/accuracy_table.md     match with MATLAB on each photo + match on all 16.7M colors
  results/mask_grid.png         output masks: rows = MATLAB / 16 / 8 / 4 bit, columns = saturation
  results/accuracy_vs_bits.png  accuracy for every bit width from 4 to 16

Usage (from the p4 folder): python3 python/compare_bits.py
"""
import glob
import os
import numpy as np
from PIL import Image, ImageDraw
import model_bits as mb
from golden_model import float_model

BITS = [16, 8, 4]
os.makedirs("results", exist_ok=True)
photos = sorted(glob.glob("images/test_sign_sat*.png"))
sat = [int(os.path.basename(p)[13:16]) / 100 for p in photos]
orig = [p for p, s in zip(photos, sat) if s == 1.0][0]
ref_orig = None


def load(p):
    a = np.asarray(Image.open(p).convert("RGB"), dtype=np.int64)
    return a, a.reshape(-1, 3)


H, W = load(orig)[0].shape[:2]
ref_orig = float_model(*load(orig)[1].T)[1]

rows = []          # (photo label, bits, match same photo, match original-photo MATLAB, white %)
masks = {}
for p, s in zip(photos, sat):
    _, px = load(p)
    ref = float_model(*px.T)[1]
    masks[("MATLAB", s)] = ref
    rows.append((s, "MATLAB", 100.0, 100 * (ref == ref_orig).mean(), 100 * ref.mean()))
    for B in BITS:
        c = mb.Fmt(B).run(*px.T)[1]
        masks[(B, s)] = c
        rows.append((s, B, 100 * (c == ref).mean(), 100 * (c == ref_orig).mean(), 100 * c.mean()))


def all_colors(B):
    f, good, n = mb.Fmt(B), 0, 0
    for r in range(256):
        g, b = np.meshgrid(np.arange(256), np.arange(256), indexing="ij")
        g, b = g.ravel(), b.ravel()
        rr = np.full_like(g, r)
        good += int((f.run(rr, g, b)[1] == float_model(rr, g, b)[1]).sum())
        n += g.size
    return 100 * good / n


allc = {B: all_colors(B) for B in BITS}

with open("results/accuracy_table.md", "w") as fh:
    fh.write("## Match with MATLAB, every possible color (16,777,216)\n\n| Bits | Match |\n|---|---|\n")
    for B in BITS:
        fh.write(f"| {B} | {allc[B]:.2f}% |\n")
    fh.write("\n## Test photo at each saturation\n\n")
    fh.write("- **Same photo**: matches MATLAB run on that same photo (hardware rounding error)\n")
    fh.write("- **vs original**: matches MATLAB on the normal photo (does it still find the sign?)\n\n")
    fh.write("| Saturation | Version | Same photo | vs original | White pixels |\n|---|---|---|---|---|\n")
    for s, v, a, o, w in rows:
        name = v if v == "MATLAB" else f"{v}-bit"
        fh.write(f"| {s:.1f} | {name} | {a:.2f}% | {o:.2f}% | {w:.1f}% |\n")

# mask grid
sc = 0.5
w, h = int(W * sc), int(H * sc)
labels = ["photo", "MATLAB"] + [f"{B}-bit" for B in BITS]
pad, top, left = 6, 22, 70
grid = Image.new("RGB", (left + len(photos) * (w + pad), top + len(labels) * (h + pad)), "white")
d = ImageDraw.Draw(grid)
for j, (p, s) in enumerate(zip(photos, sat)):
    x = left + j * (w + pad)
    d.text((x + 4, 5), f"saturation {s:.1f}", fill="black")
    grid.paste(Image.open(p).convert("RGB").resize((w, h)), (x, top))
    for i, key in enumerate(["MATLAB"] + BITS):
        m = Image.fromarray((masks[(key, s)].reshape(H, W) * 255).astype(np.uint8)).resize((w, h))
        grid.paste(m.convert("RGB"), (x, top + (i + 1) * (h + pad)))
for i, lab in enumerate(labels):
    d.text((6, top + i * (h + pad) + h // 2), lab, fill="black")
grid.save("results/mask_grid.png")

# accuracy vs bits curve (original photo and all colors, sampled)
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
_, px = load(orig)
ref = float_model(*px.T)[1]
rng = np.random.default_rng(0)
smp = rng.integers(0, 256, (400000, 3))
refs = float_model(*smp.T)[1]
bs = list(range(4, 17))
acc_p = [100 * (mb.Fmt(B).run(*px.T)[1] == ref).mean() for B in bs]
acc_c = [100 * (mb.Fmt(B).run(*smp.T)[1] == refs).mean() for B in bs]
fig, ax = plt.subplots(figsize=(6, 3.6), dpi=150)
ax.plot(bs, acc_p, "o-", label="test photo")
ax.plot(bs, acc_c, "s--", label="random colors")
ax.set_xlabel("bits")
ax.set_ylabel("match with MATLAB (%)")
ax.set_xticks(bs)
ax.grid(alpha=0.3)
ax.legend()
fig.tight_layout()
fig.savefig("results/accuracy_vs_bits.png")
with open("results/accuracy_vs_bits.txt", "w") as fh:
    fh.write("bits  photo%  random_colors%\n")
    for B, a, c in zip(bs, acc_p, acc_c):
        fh.write(f"{B:4d}  {a:6.2f}  {c:6.2f}\n")
print(open("results/accuracy_table.md").read())
print(open("results/accuracy_vs_bits.txt").read())
