#!/usr/bin/env python3
"""Shrinks the bundled brand fonts (app size). Run from the repo root:

    python3 -m venv /tmp/ftenv && /tmp/ftenv/bin/pip install fonttools brotli
    /tmp/ftenv/bin/python tools/subset_fonts.py

Reads the full fonts in tools/font-src/, writes assets/fonts/*.ttf:
  * Latin, Latin Extended-A, punctuation, currency (incl. the rupee sign U+20B9);
    other scripts (e.g. Devanagari) fall back to the system font.
  * Variable axes narrowed to what the app uses (weights 400-700/800), the optical
    size and width axes pinned. All three fonts are SIL OFL 1.1, which allows this.
"""
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

UNICODES = (
    "U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,"
    "U+0300-0304,U+2000-206F,U+2074,U+20AC,U+20B9,U+2122,U+2190-2193,"
    "U+2212,U+2215,U+2713,U+2715,U+FEFF,U+FFFD"
)
# family -> axis limits (a single value pins the axis, a tuple limits it)
FONTS = {
    "Inter": {"wght": (400, 700), "opsz": 14},
    "BricolageGrotesque": {"wght": (500, 800), "opsz": 36, "wdth": 100},
    "JetBrainsMono": {"wght": (400, 700)},
}

for name, limits in FONTS.items():
    f = TTFont(f"tools/font-src/{name}.ttf")
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.glyph_names = False
    opts.notdef_outline = True
    opts.name_IDs = [1, 2, 3, 4, 6]
    opts.hinting = False
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=subset.parse_unicodes(UNICODES))
    sub.subset(f)
    # Narrow the axes after subsetting (much less work, and the instancer
    # trips over a few glyph names in the full Inter file).
    f = instancer.instantiateVariableFont(f, limits)
    out = f"assets/fonts/{name}.ttf"
    f.save(out)
    print(name, out)
