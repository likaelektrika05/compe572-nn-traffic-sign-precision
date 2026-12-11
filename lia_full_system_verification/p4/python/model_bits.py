"""
Bit-exact model of the 3-3-1 network for any bit width B (16, 8, 4, ...).

Number format (B = total bits of every stored number):
  inputs x      : (rgb * 2^FI + 127) // 255           FI = B - 2 fraction bits (1.0 = 2^FI)
  weights, bias : round(w * 2^FW), clipped to B bits    FW = B - 5 fraction bits (range about +-16)
  neuron sum    : z = x0*w0 + x1*w1 + x2*w2 + (bias << FI)      (fraction bits FI + FW)
  ROM address   : clip(z >>> SHIFT, -2^(A-1), 2^(A-1)-1) + 2^(A-1),  SHIFT = FI + FW + 4 - A
                  so the ROM covers z from -8 to +8 in 2^A steps
  ROM value     : round(sigmoid(z) * 2^FO)                       FO = B - 2 (same as inputs)
  class         : y >= 2^(FO-1)   (0.5)

B = 16 with A = 8 is exactly the current RTL (neuron.v, sigmoid_rom.v, neural_network.v).
Default ROM address bits A = 8 (256 entries) for 16, 8 and 4 bits, same as the team RTL.

Usage:
  python3 model_bits.py vectors B IN.png OUT.hex [A]    # test vectors for the RTL testbench (A = ROM address bits)
  python3 model_bits.py rom B OUT.v                     # sigmoid ROM table as Verilog
"""
import os
import sys
import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "python"))
from golden_model import W1, b1, W2, b2, float_model  # noqa: E402

ROM_ADDR_BITS = {16: 8, 8: 8, 4: 8}   # 256-entry ROM for every width, same as the team RTL


class Fmt:
    def __init__(self, B, A=None):
        self.B = B
        self.A = A if A is not None else ROM_ADDR_BITS.get(B, min(8, B))
        self.FI = B - 2
        self.FW = B - 5
        self.FO = B - 2
        self.SHIFT = self.FI + self.FW + 4 - self.A
        lo, hi = -(2 ** (B - 1)), 2 ** (B - 1) - 1

        def q(w):
            return np.clip(np.floor(np.asarray(w) * 2.0 ** self.FW + 0.5), lo, hi).astype(np.int64)
        self.W1, self.b1, self.W2, self.b2 = q(W1), q(b1), q(W2), int(q(b2))
        n = 2 ** self.A
        z = (np.arange(n) - n // 2) * (16.0 / n)
        self.ROM = np.floor(2 ** self.FO / (1 + np.exp(-z)) + 0.5).astype(np.int64)

    def x(self, v):
        return (np.asarray(v, dtype=np.int64) * 2 ** self.FI + 127) // 255

    def neuron(self, x0, x1, x2, w, bias):
        z = x0 * w[0] + x1 * w[1] + x2 * w[2] + (int(bias) << self.FI)
        idx = z >> self.SHIFT if self.SHIFT >= 0 else z << -self.SHIFT
        half = 2 ** (self.A - 1)
        return self.ROM[np.clip(idx, -half, half - 1) + half]

    def run(self, r, g, b):
        xr, xg, xb = self.x(r), self.x(g), self.x(b)
        h = [self.neuron(xr, xg, xb, self.W1[n], self.b1[n]) for n in range(3)]
        y = self.neuron(h[0], h[1], h[2], self.W2, self.b2)
        return y, (y >= 2 ** (self.FO - 1)).astype(np.int64)

    def describe(self):
        return (f"B={self.B}: inputs/hidden Q{2}.{self.FI} (1.0={2**self.FI}), weights {self.FW} fraction bits, "
                f"ROM {2**self.A} entries (addr {self.A} bits), shift {self.SHIFT}, threshold {2**(self.FO-1)}")


def write_vectors(B, img_path, out, A=None):
    from PIL import Image
    f = Fmt(B, A)
    p = np.asarray(Image.open(img_path).convert("RGB"), dtype=np.int64).reshape(-1, 3)
    y, c = f.run(p[:, 0], p[:, 1], p[:, 2])
    digits = (B + 3) // 4
    mask = 2 ** B - 1
    with open(out, "w") as fh:
        for (r, g, b), s, k in zip(p, y, c):
            fh.write(f"{r:02x} {g:02x} {b:02x} {int(s) & mask:0{digits}x} {int(k)}\n")
    print(f"wrote {len(p)} vectors ({f.describe()}) to {out}")


def write_rom(B, out):
    f = Fmt(B)
    n = 2 ** f.A
    lines = [f"// Sigmoid ROM for the {B}-bit network: {n} entries, output = round(sigmoid(z) * {2**f.FO})",
             f"// address a -> z = (a - {n//2}) * {16/n:g}",
             f"module sigmoid_rom_{B}bit (input wire [{f.A-1}:0] addr, output reg [{B-1}:0] sigmoid_out);",
             "    always @(*) begin", "        case (addr)"]
    lines += [f"            {f.A}'d{a}: sigmoid_out = {B}'d{int(v)};" for a, v in enumerate(f.ROM)]
    lines += [f"            default: sigmoid_out = {B}'d0;", "        endcase", "    end", "endmodule", ""]
    open(out, "w").write("\n".join(lines))
    print(f"wrote {out}")


if __name__ == "__main__":
    if sys.argv[1] == "vectors":
        write_vectors(int(sys.argv[2]), sys.argv[3], sys.argv[4], int(sys.argv[5]) if len(sys.argv) > 5 else None)
    elif sys.argv[1] == "rom":
        write_rom(int(sys.argv[2]), sys.argv[3])
