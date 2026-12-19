#!/usr/bin/env python3
"""Convert stage1/stage2 artwork JPGs to Wallet-ready PNGs (定版 2026-12-17).

Pipeline per size: center-crop 4:5 -> Lanczos resize to exact px ->
pngquant 256 colors (--quality=80-100 --speed 1, libimagequant dithering;
Pillow FASTOCTREE Q256 showed banding on gradients, pngquant does not) ->
oxipng -o 4 --strip all (lossless deflate/filter optimization, ~-19%).

Sources (unchanged):
  out/stage1/{TYPE}.jpg -> recordName "{TYPE}"
  out/stage2_matrix/{PAST}/MBTI_{PRESENT}x{PAST}.jpg -> "{PRESENT}-{PAST}"
Output:
  out/pass_assets_png/{recordName}/artwork.png (358x448) / @2x (716x896) / @3x (1074x1344)
  out/pass_assets_png/shared-icons/icon.png|@2x|@3x (38/76/114, from final AppIcon-1024.png master)
Requires on PATH: pngquant (brew), oxipng (brew). Pillow via scripts/.venv.
Idempotent: records whose 3 files already exist are skipped.
Supersedes convert_pass_q128.py (Pillow palette; banding rejected).
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'out' / 'pass_assets_png'
ARTWORK_SIZES = [('artwork.png', (358, 448)), ('artwork@2x.png', (716, 896)),
                 ('artwork@3x.png', (1074, 1344))]
ICON_SIZES = [('icon.png', (38, 38)), ('icon@2x.png', (76, 76)),
              ('icon@3x.png', (114, 114))]
TMP = Path('/private/var/folders/2s/1qg0pfd16jx9r04hfmj9gbp80000gn/T/opencode/pass-convert')
TMP.mkdir(parents=True, exist_ok=True)


def crop_ratio(img: Image.Image, ratio_w: float, ratio_h: float) -> Image.Image:
    w, h = img.size
    target = ratio_w / ratio_h
    if w / h > target:
        nw = round(h * target)
        x = (w - nw) // 2
        return img.crop((x, 0, x + nw, h))
    nh = round(w / target)
    y = (h - nh) // 2
    return img.crop((0, y, w, y + nh))


def convert_one(img: Image.Image, size, dest: Path, tag: str) -> int:
    small = img.resize(size, Image.LANCZOS)
    src = TMP / f'{tag}.png'
    small.save(src, format='PNG')
    subprocess.run(
        ['pngquant', '--force', '--quality=80-100', '--speed', '1', '256',
         str(src), '--output', str(dest)],
        check=True, capture_output=True, text=True)
    subprocess.run(['oxipng', '-o', '4', '--strip', 'all', str(dest)],
                   check=True, capture_output=True, text=True)
    return dest.stat().st_size


def inventory():
    items = []
    for f in sorted((ROOT / 'out' / 'stage1').glob('*.jpg')):
        items.append((f.stem, f))
    s2 = ROOT / 'out' / 'stage2_matrix'
    for past_dir in sorted(p for p in s2.iterdir() if p.is_dir()):
        for f in sorted(past_dir.glob('*.jpg')):
            m = re.match(r'MBTI_([A-Z]{4})x([A-Z]{4})\.jpg$', f.name)
            if m:
                items.append((f'{m.group(1)}-{m.group(2)}', f))
    return items


def main():
    items = inventory()
    print(f'records to process: {len(items)}')
    OUT.mkdir(parents=True, exist_ok=True)
    failures = []
    done = skipped = 0
    total_bytes = 0
    sizes = []
    for i, (name, src) in enumerate(items, 1):
        rec_dir = OUT / name
        paths = [rec_dir / fn for fn, _ in ARTWORK_SIZES]
        if all(p.exists() for p in paths):
            skipped += 1
            continue
        try:
            rec_dir.mkdir(parents=True, exist_ok=True)
            master = crop_ratio(Image.open(src).convert('RGB'), 4, 5)
            rec_bytes = sum(
                convert_one(master, size, p, f'{name.replace("-", "_")}-{fn}')
                for p, (fn, size) in zip(paths, ARTWORK_SIZES))
            done += 1
            total_bytes += rec_bytes
            sizes.append(rec_bytes)
        except Exception as e:  # noqa: BLE001
            failures.append(f'{name}: {e}')
        if i % 32 == 0 or i == len(items):
            print(f'progress {i}/{len(items)} done={done} skip={skipped} fail={len(failures)}', flush=True)

    icon_dir = OUT / 'shared-icons'
    icon_dir.mkdir(parents=True, exist_ok=True)
    icon_master = crop_ratio(Image.open(ROOT / 'FastMBTI/App/FastMBTI/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png').convert('RGB'), 1, 1)
    for fn, size in ICON_SIZES:
        convert_one(icon_master, size, icon_dir / fn, f'icon-{fn}')
    print('icons: done (38/76/114 from final AppIcon-1024 master)')

    if sizes:
        print(f'DONE done={done} skipped={skipped} failed={len(failures)}')
        print(f'per-record MB: avg={sum(sizes)/len(sizes)/1e6:.2f} '
              f'min={min(sizes)/1e6:.2f} max={max(sizes)/1e6:.2f} '
              f'total={total_bytes/1e6:.1f}MB')
    for f in failures[:20]:
        print('FAIL', f)
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
