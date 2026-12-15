"""Convert Kaibigan's bundled PNG art to WebP at the size the app shows it.

Run from kaibigan_flutter/:  python3 tool/optimize_assets.py [--keep-png]

Why: the original exports were up to 3780 px and 17 MB each (about 270 MB in
total), which made the app huge and left cards blank while images decoded.
Flutter decodes WebP on every platform it targets, alpha included.

The full-size originals stay in git history; bring one back with
`git log --diff-filter=D -- "assets/<path>.png"` and `git checkout`.
"""

import os
import sys

from PIL import Image

# Longest side, in pixels, per folder. Sized for a 3x phone screen.
MAX_SIDE = {
    "assets/feature icons": 720,
    "assets/mood tracker": 640,
    "assets/sleep log": 640,
    "assets/mascots": 768,
    "assets/gratitude garden assets": 1100,
}
# Full-screen backgrounds get more room.
OVERRIDES = {
    "Garden BG Day.png": 1800,
    "Garden BG Night.png": 1800,
}
QUALITY = 84


def convert(path: str, max_side: int, keep_png: bool) -> tuple[int, int]:
    before = os.path.getsize(path)
    image = Image.open(path)
    image.load()
    if image.mode not in ("RGB", "RGBA"):
        image = image.convert("RGBA")
    scale = max_side / max(image.size)
    if scale < 1:
        size = (round(image.width * scale), round(image.height * scale))
        image = image.resize(size, Image.LANCZOS)
    target = os.path.splitext(path)[0] + ".webp"
    image.save(target, "WEBP", quality=QUALITY, method=6)
    if not keep_png:
        os.remove(path)
    return before, os.path.getsize(target)


def main() -> None:
    keep_png = "--keep-png" in sys.argv
    total_before = total_after = 0
    for folder, side in MAX_SIDE.items():
        for name in sorted(os.listdir(folder)):
            if not name.lower().endswith(".png"):
                continue
            before, after = convert(
                os.path.join(folder, name), OVERRIDES.get(name, side), keep_png
            )
            total_before += before
            total_after += after
            print(f"{folder}/{name}: {before // 1024} KB -> {after // 1024} KB")
    print(f"Total: {total_before / 1e6:.1f} MB -> {total_after / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
