"""
Make versions of a photo with less or more color (saturation).

Same math as MATLAB rgb2hsv -> multiply S -> hsv2rgb (see ../matlab/make_saturated_images.m).
  factor 0.0 = gray (no color), 1.0 = original, 2.0 = twice as colorful (capped at full color)

Usage: python3 saturate.py IN.png OUT_DIR
"""
import sys
import os
import numpy as np
from PIL import Image

FACTORS = [0.0, 0.5, 1.0, 1.5, 2.0]


def rgb2hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    v = rgb.max(-1)
    c = v - rgb.min(-1)
    s = np.where(v > 0, c / np.where(v > 0, v, 1), 0)
    safe = np.where(c > 0, c, 1)
    h = np.where(v == r, (g - b) / safe,
        np.where(v == g, 2 + (b - r) / safe, 4 + (r - g) / safe)) / 6
    h = np.where(c > 0, h % 1.0, 0)
    return np.stack([h, s, v], -1)


def hsv2rgb(hsv):
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    rgb = np.zeros(hsv.shape)
    for k, (a, b_, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        m = i == k
        rgb[m] = np.stack([a[m], b_[m], c[m]], -1)
    return rgb


def saturate(img_u8, factor):
    hsv = rgb2hsv(img_u8.astype(np.float64) / 255)
    hsv[..., 1] = np.clip(hsv[..., 1] * factor, 0, 1)
    return np.clip(np.floor(hsv2rgb(hsv) * 255 + 0.5), 0, 255).astype(np.uint8)


if __name__ == "__main__":
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    img = np.asarray(Image.open(src).convert("RGB"))
    for f in FACTORS:
        name = os.path.join(out, f"test_sign_sat{int(f * 100):03d}.png")
        Image.fromarray(saturate(img, f)).save(name)
        print("wrote", name)
