#!/usr/bin/env python3
"""V2 frame-thickness measurement (Amendment 5): per side, at 1080x1920.

Method (from the rendered screenshot only, no code values):
Walk outward from the board centre along the centre row/column.
- Felt = green-dominant pixels (G > R). The walk leaves the felt at the inner border.
- Frame = brown/dark pixels (R >= G: walnut wood, dark borders, light bevel).
  The walk leaves the frame when pixels turn green-dominant again (background felt).
- Frame thickness per side = felt edge - frame outer edge. Minimum 48 per side.
The gold inner line (0.28 alpha over dark felt) still reads green-dominant, so it
does not break the felt walk. Edge tolerance is ~2px (anti-aliasing).

Usage: python3 measure_v2.py <screenshot.png>
"""
import sys
import numpy as np
from PIL import Image


def is_felt(px):
    r, g, _b = (int(v) for v in px)
    return g > r


def is_frame(px):
    r, g, _b = (int(v) for v in px)
    return r >= g


def measure_line(line, centre):
    """Walk both directions from centre; return (neg_thickness, pos_thickness)."""
    def walk(step):
        # 1) felt edge: last green-dominant pixel (tolerate up to 4 grain pixels)
        i = centre
        last_felt = centre
        bad = 0
        while 0 <= i < len(line):
            if is_felt(line[i]):
                last_felt = i
                bad = 0
            else:
                bad += 1
                if bad >= 5:
                    break
            i += step
        # 2) frame outer edge: last brown/dark pixel after the felt edge
        j = last_felt + step
        last_frame = last_felt
        bad = 0
        while 0 <= j < len(line):
            if is_frame(line[j]):
                last_frame = j
                bad = 0
            else:
                bad += 1
                if bad >= 5:
                    break
            j += step
        return abs(last_frame - last_felt)
    return walk(-1), walk(1)


def main(path):
    im = np.asarray(Image.open(path).convert("RGB"))
    h, w, _ = im.shape
    assert (w, h) == (1080, 1920), f"expected 1080x1920, got {w}x{h}"
    # board centre: the felt is brightest near the centre; use the image centre,
    # which lies inside the board felt on the match screen.
    cy, cx = h // 2, w // 2
    # nudge the centre to a felt pixel if needed
    while not is_felt(im[cy, cx]) and cy < h - 10:
        cy += 1
    left, right = measure_line(im[cy], cx)
    top, bottom = measure_line(im[:, cx], cy)
    print(f"V2: centre used ({cx},{cy}); frame thickness px — "
          f"left={left} right={right} top={top} bottom={bottom} (min 48 per side)")
    ok = min(left, right, top, bottom) >= 48
    print("V2:", "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
