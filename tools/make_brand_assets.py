#!/usr/bin/env python3
"""Derive every launcher-icon and splash image from ONE logo file.

    python3 tools/make_brand_assets.py path/to/logo.png
    dart run flutter_launcher_icons
    dart run flutter_native_splash:create

Best input: a square PNG, at least 1024x1024, logo mark on a TRANSPARENT
background. An opaque background still works for the iOS icon but will show a
visible square on Android's adaptive icon, so the script warns about it.
"""
import sys
from pathlib import Path

from PIL import Image

NAVY = (11, 16, 32, 255)  # #0B1020, brand background
OUT = Path(__file__).resolve().parent.parent / "assets" / "branding"


def fit(logo: Image.Image, canvas: int, fraction: float) -> Image.Image:
    """Logo scaled to `fraction` of the canvas, centred, on transparency."""
    size = int(canvas * fraction)
    scale = min(size / logo.width, size / logo.height)
    w, h = max(1, round(logo.width * scale)), max(1, round(logo.height * scale))
    resized = logo.resize((w, h), Image.LANCZOS)
    layer = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    layer.paste(resized, ((canvas - w) // 2, (canvas - h) // 2), resized)
    return layer


def main(src: str) -> None:
    logo = Image.open(src).convert("RGBA")
    if min(logo.size) < 512:
        print(f"warning: logo is only {logo.size}; use 1024x1024 or larger")
    if logo.getchannel("A").getextrema()[0] == 255:
        print("warning: logo has no transparency; Android's adaptive icon will "
              "show a square. Prefer a transparent PNG.")
    OUT.mkdir(parents=True, exist_ok=True)

    # iOS / legacy Android icon: flat, no alpha (App Store rejects alpha).
    icon = Image.new("RGBA", (1024, 1024), NAVY)
    icon.alpha_composite(fit(logo, 1024, 0.72))
    icon.convert("RGB").save(OUT / "icon.png")

    # Android adaptive foreground: keep the mark inside the 66% safe zone.
    fit(logo, 1024, 0.58).save(OUT / "icon_foreground.png")

    # Splash artwork, centred on the navy splash colour by the generator.
    fit(logo, 1152, 0.60).save(OUT / "splash.png")
    print("wrote", ", ".join(p.name for p in sorted(OUT.glob("*.png"))))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
