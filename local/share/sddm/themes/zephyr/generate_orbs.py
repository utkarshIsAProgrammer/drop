#!/usr/bin/env python3
"""Generate radial glow orbs and vignette PNGs for the Zephyr SDDM theme."""
import sys, os
from PIL import Image


def radial_mask(size, exponent=1.7, invert=False):
    grad = Image.radial_gradient('L')          # 256x256: 0 center -> 255 edge
    grad = grad.resize((size, size))
    if invert:                                  # dark edges (vignette)
        lut = [int(((p / 255.0) ** exponent) * 255) for p in range(256)]
    else:                                       # bright center (orb)
        lut = [int(((1.0 - p / 255.0) ** exponent) * 255) for p in range(256)]
    return grad.point(lut)


def make_orb(path, hexcolor, size=512, exponent=1.7, alpha=160):
    c = hexcolor.lstrip('#')
    if len(c) != 6:
        c = "ffb68f"
    r, g, b = int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16)
    mask = radial_mask(size, exponent=exponent)
    if alpha < 255:
        mask = mask.point(lambda p: int(p * alpha / 255))
    img = Image.new("RGBA", (size, size), (r, g, b, 0))
    img.putalpha(mask)
    img.save(path)


def make_vignette(path, size=1024, exponent=2.0, max_alpha=150):
    mask = radial_mask(size, exponent=exponent, invert=True)
    mask = mask.point(lambda p: int(p * max_alpha / 255))
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    img.putalpha(mask)
    img.save(path)


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "orbs"
    accent = sys.argv[2] if len(sys.argv) > 2 else "#ffb68f"
    os.makedirs(outdir, exist_ok=True)

    make_orb(os.path.join(outdir, "orb_a.png"), accent, alpha=165)
    make_orb(os.path.join(outdir, "orb_b.png"), accent, alpha=110)
    make_orb(os.path.join(outdir, "orb_c.png"), accent, alpha=75)
    make_vignette(os.path.join(outdir, "vignette.png"))
    print("[Zephyr] generated orbs + vignette in", outdir)


if __name__ == "__main__":
    main()
