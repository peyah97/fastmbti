#!/usr/bin/env python3
"""Convert stage1/stage2 artwork JPGs to Q128 palette PNGs for Wallet passes.

Sources (unchanged):
  out/stage1/{TYPE}.jpg                          -> recordName "{TYPE}"
  out/stage2_matrix/{PAST}/MBTI_{PRESENT}x{PAST}.jpg -> recordName "{PRESENT}-{PAST}"
Output (one dir per recordName):
  out/pass_assets_q128/{recordName}/artwork.png (358x448)
  out/pass_assets_q128/{recordName}/artwork@2x.png (716x896)
  out/pass_assets_q128/{recordName}/artwork@3x.png (1074x1344)
Plus shared-icons/ icon.png|@2x|@3x (38/76/114) center-cropped from stage1 INTJ.
Encoding: center-crop 4:5, Lanczos resize to exact sizes, Pillow FASTOCTREE
quantize to 128 colors + Floyd-Steinberg dither, PNG optimize compress_level=9.
Idempotent: records whose 3 files already exist are skipped.
"""
import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'out' / 'pass_assets_q128'
ARTWORK_SIZES = [('artwork.png', (358, 448)), ('artwork@2x.png', (716, 896)),
                 ('artwork@3x.png', (1074, 1344))]
ICON_SIZES = [('icon.png', (38, 38)), ('icon@2x.png', (76, 76)),
              ('icon@3x.png', (114, 114))]


def crop_ratio(img: Image.Image, ratio_w: float, ratio_h: float) -> Image.Image:
    w, h = img.size
    target = ratio_w / ratio_h
    if w / h > target:  # too wide -> crop width
        nw = round(h * target)
        x = (w - nw) // 2
        return img.crop((x, 0, x + nw, h))
    nh = round(w / target)
    y = (h - nh) // 2
    return img.crop((0, y, w, y + nh))


def save_q128(img: Image.Image, size, path: Path) -> int:
    small = img.resize(size, Image.LANCZOS)
    q = small.quantize(colors=128, method=Image.Quantize.FASTOCTREE,
                       dither=Image.Dither.FLOYDSTEINBERG)
    q.save(path, format='PNG', optimize=True, compress_level=9)
    return path.stat().st_size


def inventory():
    items = []
    s1 = ROOT / 'out' / 'stage1'
    for f in sorted(s1.glob('*.jpg')):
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
            rec_bytes = sum(save_q128(master, size, p)
                            for p, (_, size) in zip(paths, ARTWORK_SIZES))
            done += 1
            total_bytes += rec_bytes
            sizes.append(rec_bytes)
        except Exception as e:  # noqa: BLE001 - report and continue like upload script
            failures.append(f'{name}: {e}')
        if i % 32 == 0 or i == len(items):
            print(f'progress {i}/{len(items)} done={done} skip={skipped} fail={len(failures)}')

    # shared-icons from stage1 INTJ center square crop
    icon_dir = OUT / 'shared-icons'
    icon_dir.mkdir(parents=True, exist_ok=True)
    icon_master = crop_ratio(Image.open(ROOT / 'out' / 'stage1' / 'INTJ.jpg').convert('RGB'), 1, 1)
    for fn, size in ICON_SIZES:
        save_q128(icon_master, size, icon_dir / fn)
    print('icons: done (38/76/114 from stage1 INTJ center crop)')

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
