"""Procedural texture generation for Friends Group Phase 2 (W2, round 1).
Deterministic (seed 20261208). Outputs are generated assets, not random web assets.
Run: python3 /tmp/gen_textures.py  -> /tmp/tex/
- felt_board.png 1024x768: radial em-400 centre -> em-800 edges + fibrous streaks + speckle
- wood_h.png 1024x128: walnut, grain along x (top/bottom frame)
- wood_v.png 128x1024: walnut, grain along y (left/right frame)
Measurement (V1 approved method): isolate felt, subtract Gaussian blur radius 8px,
std dev of residual, per channel, averaged.
"""
import numpy as np
from PIL import Image, ImageFilter

rng = np.random.default_rng(20261208)
OUT = "/tmp/tex"
import os
os.makedirs(OUT, exist_ok=True)

def hex2rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], dtype=np.float64)

# ---------- FELT ----------
W, H = 1024, 768
yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
cx, cy = W / 2.0, H / 2.0
r = np.sqrt(((xx - cx) / (W * 0.62)) ** 2 + ((yy - cy) / (H * 0.62)) ** 2)
r = np.clip(r, 0, 1)
c_centre = hex2rgb("#2A7A58")
c_mid = hex2rgb("#1D5A41")
c_edge = hex2rgb("#103624")
base = np.zeros((H, W, 3))
for ch in range(3):
    base[..., ch] = np.where(r < 0.45,
                             c_centre[ch] + (c_mid[ch] - c_centre[ch]) * (r / 0.45),
                             c_mid[ch] + (c_edge[ch] - c_mid[ch]) * ((r - 0.45) / 0.55))
img = base.copy()
# fibrous streaks: short horizontal fibres, lighter and darker
for _ in range(9000):
    y = int(rng.integers(0, H))
    x = int(rng.integers(0, W - 60))
    ln = int(rng.integers(12, 70))
    light = rng.random() < 0.5
    amp = rng.uniform(6, 18) * (1 if light else -1)
    img[y, x:x + ln] += amp
# fine vertical fibre speckle (short 1-3px verticals)
for _ in range(6000):
    y = int(rng.integers(0, H - 3))
    x = int(rng.integers(0, W))
    amp = rng.uniform(4, 12) * (1 if rng.random() < 0.5 else -1)
    img[y:y + 3, x] += amp
# speckle noise
img += rng.normal(0, 7.0, (H, W, 3))
img = np.clip(img, 0, 255).astype(np.uint8)
Image.fromarray(img).save(f"{OUT}/felt_board.png")

# V1 measurement on the generated felt
im = Image.open(f"{OUT}/felt_board.png").convert("RGB")
blur = im.filter(ImageFilter.GaussianBlur(8))
a = np.asarray(im).astype(np.float64)
b = np.asarray(blur).astype(np.float64)
res = a - b
print("felt V1 stddev per channel:", res.std(axis=(0, 1)), "mean:", res.std(axis=(0, 1)).mean())
print("felt mean colour:", a.mean(axis=(0, 1)))

# ---------- WOOD ----------
def wood(w, h, horizontal=True):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float64)
    # grain coordinate: across the short axis, warped by sine along the long axis
    if horizontal:
        across, along = yy, xx
        L, S = w, h
    else:
        across, along = xx, yy
        L, S = h, w
    warp = 6.0 * np.sin(along / 90.0) + 3.0 * np.sin(along / 31.0 + 1.7)
    g = (across + warp) / max(S, 1)
    # long grain bands
    band = np.sin(g * np.pi * 2 * 9.0 + 0.8 * np.sin(along / 140.0))
    band2 = np.sin(g * np.pi * 2 * 23.0 + 2.0)
    t = 0.5 + 0.5 * band
    t2 = 0.5 + 0.5 * band2
    c_light = hex2rgb("#6A4A2B")
    c_mid = hex2rgb("#4A3520")
    c_dark = hex2rgb("#2C1F12")
    out = np.zeros((h, w, 3))
    for ch in range(3):
        v = c_mid[ch] + (c_light[ch] - c_mid[ch]) * (t - 0.5) * 1.1 + (c_dark[ch] - c_mid[ch]) * (0.5 - t2) * 0.9
        out[..., ch] = v
    # fine streaks along grain
    for _ in range(2500):
        if horizontal:
            y = int(rng.integers(0, h)); x = int(rng.integers(0, w - 80)); ln = int(rng.integers(30, 120))
            out[y, x:x + ln] += rng.uniform(-14, 14)
        else:
            x = int(rng.integers(0, w)); y = int(rng.integers(0, h - 80)); ln = int(rng.integers(30, 120))
            out[y:y + ln, x] += rng.uniform(-14, 14)
    # long-axis gradient: lighter at one end (light from top-left in game)
    grad = np.linspace(0.92, 1.08, L)
    if horizontal:
        out *= grad[None, :, None]
    else:
        out *= grad[:, None, None]
    return np.clip(out, 0, 255).astype(np.uint8)

Image.fromarray(wood(1024, 128, True)).save(f"{OUT}/wood_h.png")
Image.fromarray(wood(128, 1024, False)).save(f"{OUT}/wood_v.png")
print("wood_h mean:", np.asarray(Image.open(f"{OUT}/wood_h.png")).mean(axis=(0, 1)))
print("wood_v mean:", np.asarray(Image.open(f"{OUT}/wood_v.png")).mean(axis=(0, 1)))
print("done")
