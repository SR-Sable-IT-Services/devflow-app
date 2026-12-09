# Branding assets

The PNGs here are generated, not hand-edited. Give the script one logo
(square PNG, 1024px or larger, mark on a transparent background):

```bash
tools/apply_branding.sh path/to/logo.png
```

This runs `tools/make_brand_assets.py`, `flutter_launcher_icons` and
`flutter_native_splash`, and repairs an Xcode setting the icon tool breaks.

Commit the generated images and the native files the two tools update.
The web repo has the source logo at `frontend/public/logo-1024x1024.png`.
