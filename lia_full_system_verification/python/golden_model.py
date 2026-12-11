"""
COMPE 572 Project 7 - Full system verification (Lia Surguladze)

Two reference models of the 3-3-1 RGB network:
  float_model  - same math as matlab/test_new_image.m (double precision)
  fixed_model  - bit-exact copy of neural_network.v + neuron.v + sigmoid_rom.v

Usage:
  python3 golden_model.py sweep              # all 2^24 colors: float vs fixed
  python3 golden_model.py vectors N SEED OUT # write N test vectors for the RTL testbench
"""
import sys
import numpy as np

# ---- Trained weights from matlab/trained_image_nn.mat (full double precision)
W1 = np.array([[-4.4273106022633222, -4.0447061749983924,  8.5485539257737049],
               [-2.8679998115631729, -2.1898681664664581,  3.9938595332094939],
               [ 2.6063281586571154,  2.1372542901233529, -4.8706762610746610]])
b1 = np.array([1.2699241339856360, 1.0865287865611541, -0.61069492205075604])
W2 = np.array([-11.359181741113732, -5.2743892742667189, 7.0318207863392166])
b2 = 3.3000349551823405

# ---- Same values rounded to Q5.11, exactly as hard-coded in neural_network.v
def q511(x):
    return np.floor(np.asarray(x) * 2048 + 0.5).astype(np.int64)  # MATLAB round()
W1q, b1q, W2q, b2q = q511(W1), q511(b1), q511(W2), int(q511(b2))
assert W1q.tolist() == [[-9067, -8284, 17507], [-5874, -4485, 8179], [5338, 4377, -9975]]
assert b1q.tolist() == [2601, 2225, -1251]
assert W2q.tolist() == [-23264, -10802, 14401] and b2q == 6758

# ---- Sigmoid ROM, same formula as rtl/generate_sigmoid_rom.m
ROM = np.array([int(np.floor(2**14 / (1 + np.exp(-(a - 128) / 16)) + 0.5))
                for a in range(256)], dtype=np.int64)


def float_model(r, g, b):
    x = np.stack([r, g, b]).astype(np.float64) / 255.0
    h = 1 / (1 + np.exp(-(W1 @ x + b1[:, None])))
    y = 1 / (1 + np.exp(-(W2 @ h + b2)))
    return y, (y >= 0.5).astype(np.int64)


def rgb_to_q14(v):
    return (np.asarray(v, dtype=np.int64) * 16384 + 127) // 255


def neuron_fixed(x0, x1, x2, w, bias):
    z = x0 * w[0] + x1 * w[1] + x2 * w[2] + (bias << 14)   # Q7.25
    idx = z >> 21                                            # arithmetic shift
    addr = np.clip(idx, -128, 127) + 128
    return ROM[addr]


def fixed_model(r, g, b):
    xr, xg, xb = rgb_to_q14(r), rgb_to_q14(g), rgb_to_q14(b)
    h = [neuron_fixed(xr, xg, xb, W1q[n], int(b1q[n])) for n in range(3)]
    y = neuron_fixed(h[0], h[1], h[2], W2q, b2q)
    return y, (y >= 8192).astype(np.int64)


def sweep():
    """Every RGB color (16,777,216) through both models."""
    total = mism = fp = fn = 0
    max_err = 0.0
    det_float = det_fixed = 0
    for r in range(256):
        g, b = np.meshgrid(np.arange(256), np.arange(256), indexing="ij")
        g, b = g.ravel(), b.ravel()
        rr = np.full_like(g, r)
        yf, cf = float_model(rr, g, b)
        yq, cq = fixed_model(rr, g, b)
        total += g.size
        mism += int(np.sum(cf != cq))
        fp += int(np.sum((cq == 1) & (cf == 0)))
        fn += int(np.sum((cq == 0) & (cf == 1)))
        det_float += int(cf.sum()); det_fixed += int(cq.sum())
        max_err = max(max_err, float(np.max(np.abs(yq / 16384 - yf))))
    print(f"colors tested            : {total}")
    print(f"class mismatches         : {mism} ({100*mism/total:.4f}%)")
    print(f"  fixed=1, MATLAB=0      : {fp}")
    print(f"  fixed=0, MATLAB=1      : {fn}")
    print(f"class agreement          : {100*(1-mism/total):.4f}%")
    print(f"colors detected (MATLAB) : {det_float}")
    print(f"colors detected (RTL)    : {det_fixed}")
    print(f"max |score error|        : {max_err:.5f}")


def vectors(n, seed, out):
    """Directed corners + random colors, with bit-exact expected RTL score."""
    pts = []
    edge = [0, 1, 127, 128, 254, 255]
    pts += [(r, g, b) for r in edge for g in edge for b in edge]        # 216 corners
    pts += [(v, v, v) for v in range(256)]                                # gray ramp
    pts += [(v, 0, 0) for v in range(256)] + [(0, v, 0) for v in range(256)] \
         + [(0, 0, v) for v in range(256)]                                # single channel ramps
    rest = n - len(pts)
    x = seed                                   # simple LCG so any tool can rebuild the same set
    for _ in range(max(rest, 0)):
        c = []
        for _ in range(3):
            x = (1103515245 * x + 12345) % 2**31
            c.append((x >> 16) & 0xFF)
        pts.append(tuple(c))
    p = np.array(pts[:n], dtype=np.int64)
    yq, cq = fixed_model(p[:, 0], p[:, 1], p[:, 2])
    yf, cf = float_model(p[:, 0], p[:, 1], p[:, 2])
    with open(out, "w") as f:
        for (r, g, b), s, c in zip(p, yq, cq):
            f.write(f"{r:02x} {g:02x} {b:02x} {int(s):04x} {int(c)}\n")
    with open(out.replace(".hex", "_matlab_class.txt"), "w") as f:
        for c in cf:
            f.write(f"{int(c)}\n")
    print(f"wrote {len(p)} vectors to {out}")


def image(path, out):
    """Every pixel of an RGB image (row by row) as test vectors."""
    from PIL import Image
    p = np.asarray(Image.open(path).convert("RGB"), dtype=np.int64).reshape(-1, 3)
    yq, cq = fixed_model(p[:, 0], p[:, 1], p[:, 2])
    yf, cf = float_model(p[:, 0], p[:, 1], p[:, 2])
    with open(out, "w") as f:
        for (r, g, b), s, c in zip(p, yq, cq):
            f.write(f"{r:02x} {g:02x} {b:02x} {int(s):04x} {int(c)}\n")
    with open(out.replace(".hex", "_matlab_class.txt"), "w") as f:
        for c in cf:
            f.write(f"{int(c)}\n")
    print(f"wrote {len(p)} pixels from {path} to {out}")


if __name__ == "__main__":
    if sys.argv[1] == "sweep":
        sweep()
    elif sys.argv[1] == "image":
        image(sys.argv[2], sys.argv[3])
    else:
        vectors(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4])
