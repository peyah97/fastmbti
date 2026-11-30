#!/usr/bin/env python3
"""Convert source artwork into Apple Wallet Pass Designer / .pkpass image assets.

Rules (docs/plan/add-to-wallet.md §3, Apple "Creating a pass with Pass Designer"):
  - format: PNG (never JPG), RGB or RGBA; no EXIF orientation surprises
  - each slot needs @1x / @2x / @3x files
  - posterGeneric artwork is 4:5 -> 358x448 / 716x896 / 1074x1344 pt-pixels
  - logo/primaryLogo/icon/... are separate artwork, never cropped from the card

Usage:
  python3 scripts/make_pass_assets.py ~/Downloads/flow-image.jpg -o out/pass_assets
  python3 scripts/make_pass_assets.py ~/Downloads/artwork/*.jpg -o out/pass_assets
  python3 scripts/make_pass_assets.py artwork.jpg --logo logo.png --icon icon.png \
      --primary-logo primary.png -o out/pass_assets

The first run creates scripts/.venv and installs Pillow if it is missing.

Slot sizes at @1x (multiplied by 2 and 3 for @2x/@3x):
  artwork        358x448   (4:5, center-cropped from source)
  icon            38x38    (Pass Builder PassPackage requirement; --icon-size 29 for older docs)
  logo           160x50    (width 50-160, height 50)
  primaryLogo    126x30    (width 30-126, height 30)
  secondaryLogo  135x12    (width 12-135, height 12)
  thumbnail       90x90    (width 60-90, height 90)
  strip          375x144   (coupon / store card only, not used by posterGeneric)

Reference: https://developer.apple.com/documentation/walletpasses/creating-a-pass-with-pass-designer
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

# --- bootstrap Pillow -------------------------------------------------------
try:
    from PIL import Image, ImageOps
except ImportError:
    if os.environ.get("_PASS_ASSETS_BOOTSTRAPPED") == "1":
        raise SystemExit("Pillow is still unavailable after bootstrap.")
    venv = Path(__file__).resolve().parent / ".venv"
    venv_python = venv / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
    print(f"Pillow not found; creating {venv} ...", file=sys.stderr)
    subprocess.run([sys.executable, "-m", "venv", str(venv)], check=True)
    subprocess.run([str(venv_python), "-m", "pip", "install", "-q", "Pillow"], check=True)
    env = dict(os.environ, _PASS_ASSETS_BOOTSTRAPPED="1")
    os.execve(str(venv_python), [str(venv_python), str(Path(__file__).resolve()), *sys.argv[1:]], env)

try:
    RESAMPLING = Image.Resampling.LANCZOS
except AttributeError:  # Pillow < 9.1
    RESAMPLING = Image.LANCZOS

IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".heic", ".webp", ".tif", ".tiff"}

# slot -> (@1x width, @1x height)
SLOT_1X = {
    "artwork": (358, 448),
    "icon": (38, 38),
    "logo": (160, 50),
    "primaryLogo": (126, 30),
    "secondaryLogo": (135, 12),
    "thumbnail": (90, 90),
    "strip": (375, 144),
}
CARD_SIZE = (1080, 1350)
SCALES = (1, 2, 3)

# Apple convention: @1x has no suffix.
def asset_name(slot: str, scale: int) -> str:
    return f"{slot}.png" if scale == 1 else f"{slot}@{scale}x.png"


def load_image(path: Path) -> Image.Image:
    with Image.open(path) as raw:
        img = ImageOps.exif_transpose(raw)
        img.load()
    if "A" in img.getbands() or img.info.get("transparency") is not None:
        return img.convert("RGBA")
    return img.convert("RGB")


def crop_to_ratio(img: Image.Image, size: tuple[int, int], anchor: str) -> Image.Image:
    """Center/top/bottom crop so the aspect ratio matches size exactly."""
    target = size[0] / size[1]
    w, h = img.size
    if abs(w / h - target) < 1e-6:
        return img
    if w / h > target:  # too wide: trim sides
        new_w, new_h = round(h * target), h
    else:  # too tall: trim top/bottom (flow.google.com 896x1200 lands here)
        new_w, new_h = w, round(w / target)
    x = (w - new_w) // 2
    y = {"top": 0, "bottom": h - new_h}.get(anchor, (h - new_h) // 2)
    return img.crop((x, y, x + new_w, y + new_h))


def fit_on_canvas(img: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Scale brand artwork to fit inside size, centered on a transparent canvas."""
    fit = img.copy()
    fit.thumbnail(size, RESAMPLING)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.paste(fit, ((size[0] - fit.width) // 2, (size[1] - fit.height) // 2))
    return canvas


def save_png(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG", optimize=True)
    with Image.open(path) as check:
        if check.format != "PNG" or check.size != img.size:
            raise RuntimeError(f"PNG verification failed: {path}")


def emit_slot(
    img: Image.Image,
    slot: str,
    outdir: Path,
    size_1x: tuple[int, int],
    fit: bool,
    warnings: list[str],
    source_name: str,
) -> dict:
    files = {}
    for scale in SCALES:
        size = (size_1x[0] * scale, size_1x[1] * scale)
        if fit:
            out = fit_on_canvas(img, size)
            if scale == 1 and abs(img.width / img.height - size[0] / size[1]) > 1e-3:
                warnings.append(
                    f"{source_name}: {slot} is padded to {size[0]}x{size[1]} "
                    "(source aspect ratio differs)."
                )
            out = out.convert("RGBA")
        else:
            if size[0] > img.width or size[1] > img.height:
                warnings.append(
                    f"{source_name}: {slot}@{scale}x is upscaled from "
                    f"{img.width}x{img.height}; supply a larger source for sharp output."
                )
            out = img.resize(size, RESAMPLING)
        name = asset_name(slot, scale)
        path = outdir / name
        save_png(out, path)
        files[f"{scale}x"] = {"file": path.name, "width": size[0], "height": size[1]}
    return files


def collect_inputs(inputs: list[str]) -> list[Path]:
    paths: list[Path] = []
    for raw in inputs:
        p = Path(raw).expanduser()
        if p.is_dir():
            paths.extend(sorted(f for f in p.rglob("*") if f.suffix.lower() in IMAGE_EXTS))
        elif p.is_file():
            paths.append(p)
        else:
            raise SystemExit(f"Input not found: {raw}")
    return paths


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        description="Crop/convert images to Apple Wallet pass PNG assets (@1x/@2x/@3x).",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__.split("Usage:", 1)[1] if "Usage:" in __doc__ else "",
    )
    p.add_argument("inputs", nargs="+", help="artwork image files, or directories of images")
    p.add_argument("-o", "--outdir", default="out/pass_assets", help="output directory (default: out/pass_assets)")
    p.add_argument("--name", help="override output subfolder name (only with one input)")
    p.add_argument("--crop", choices=("center", "top", "bottom"), default="center",
                   help="which part to keep when trimming to 4:5 (default: center)")
    p.add_argument("--no-card", action="store_true", help="skip the 1080x1350 app card PNG")
    p.add_argument("--icon-size", choices=(29, 38), type=int, default=38,
                   help="icon @1x size: 38 required by Pass Builder, 29 in older Apple docs")
    p.add_argument("--logo", help="brand logo image -> logo.png / @2x / @3x")
    p.add_argument("--icon", help="app icon image -> icon.png / @2x / @3x")
    p.add_argument("--primary-logo", help="primaryLogo image -> primaryLogo.png / @2x / @3x")
    p.add_argument("--secondary-logo", help="secondaryLogo image -> secondaryLogo.png / @2x / @3x")
    p.add_argument("--thumbnail", help="thumbnail image -> thumbnail.png / @2x / @3x")
    p.add_argument("--strip", help="strip image -> strip.png / @2x / @3x")
    return p


def main() -> None:
    args = build_parser().parse_args()

    # Shared brand slots live at the output root (one per pass, not per type).
    brand_flags = {
        "logo": args.logo,
        "icon": args.icon,
        "primaryLogo": args.primary_logo,
        "secondaryLogo": args.secondary_logo,
        "thumbnail": args.thumbnail,
        "strip": args.strip,
    }
    brand_paths = {Path(v).expanduser().resolve() for v in brand_flags.values() if v}

    inputs = [p for p in collect_inputs(args.inputs) if p.resolve() not in brand_paths]
    if not inputs and not brand_paths:
        raise SystemExit("No artwork images found in the given inputs.")
    if args.name and len(inputs) > 1:
        raise SystemExit("--name requires exactly one artwork image.")

    outdir = Path(args.outdir).expanduser().resolve()
    outdir.mkdir(parents=True, exist_ok=True)
    SLOT_1X["icon"] = (args.icon_size, args.icon_size)

    for slot, value in brand_flags.items():
        if not value:
            continue
        src = Path(value).expanduser()
        if not src.is_file():
            raise SystemExit(f"Asset not found: {value}")
        warnings: list[str] = []
        emit_slot(load_image(src), slot, outdir, SLOT_1X[slot], True, warnings, src.name)
        print(f"{src.name} -> {outdir} [{', '.join(asset_name(slot, s) for s in SCALES)}]")
        for warning in warnings:
            print(f"  warning: {warning}")

    for src in inputs:
        name = args.name or src.stem
        target = outdir / name
        warnings = []
        img = load_image(src)
        cropped = crop_to_ratio(img, SLOT_1X["artwork"], args.crop)
        files = emit_slot(cropped, "artwork", target, SLOT_1X["artwork"], False, warnings, src.name)
        manifest = {
            "slot": "artwork",
            "source": str(src),
            "source_size": list(img.size),
            "crop": {"anchor": args.crop, "size": list(cropped.size)},
            "outputs": files,
            "warnings": warnings,
        }
        if not args.no_card:
            card_path = target / f"{name}-card.png"
            save_png(cropped.resize(CARD_SIZE, RESAMPLING), card_path)
            manifest["outputs"]["card"] = {"file": card_path.name, "width": CARD_SIZE[0], "height": CARD_SIZE[1]}
        (target / "manifest.json").write_text(
            json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )
        print(f"{src.name} -> {target} [{', '.join(asset_name('artwork', s) for s in SCALES)}"
              + (f", {name}-card.png" if not args.no_card else "") + "]")
        for warning in warnings:
            print(f"  warning: {warning}")


if __name__ == "__main__":
    main()
