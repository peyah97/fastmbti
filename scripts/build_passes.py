#!/usr/bin/env python3
"""Build unsigned test Wallet pass bundles from generated PNG assets.

This is now an OFFLINE TEST tool only; the production path is scripts/worker-sign/
(CloudKit assets + Cloudflare Worker signing). Final pass layout: header = type(s),
primary = name / TYPE(now) / CTX, footer = fastmbti, backFields = disclaimer /
contact / App Store / Privacy / created date. No QR, no BEST MATCH, no Featured Action.
Signing is delegated to `buildpass sign`. Certificates/keys are never read by this script.

Input layout (produced by make_pass_assets.py):
  out/pass_assets/icon.png, icon@2x.png, icon@3x.png      (shared)
  out/pass_assets/logo.png, ...                            (shared, optional)
  out/pass_assets/primaryLogo.png, ...                     (shared, optional)
  out/pass_assets/<TYPE>/artwork.png, @2x, @3x             (16 folders)

Usage:
  python3 scripts/build_passes.py --assets out/pass_assets --out out/passes
  python3 scripts/build_passes.py --sign \
      --p12 ~/.keys/fastmbti-pass/fastmbti-pass.p12 \
      --wwdr /path/to/AppleWWDRCA.cer
  # export BUILDPASS_PASS_CERTIFICATE_PASSWORD=<keychain value> before --sign

Reference: https://github.com/apple/pass-builder
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
from pathlib import Path

PASS_TYPE_ID = "pass.fastmbti.result"
TEAM_ID = "AMX7659GJJ"
ORG_NAME = "fastmbti"  # 2026-11-27: 商標風險知情接受；Fast Type 僅為送審備案名
APP_ID = "6838271103"
APP_STORE_URL = f"https://apps.apple.com/app/id{APP_ID}"
PRIVACY_URL = "https://fastmbti.nobaggage2rome.com/privacy"
CONTACT_EMAIL = "support@fastmbti.nobaggage2rome.com"

# type, serial suffix, cognitive functions (BEST MATCH 已移除)
TYPES = [
    ("INTJ", "0428", "NI-TE"),
    ("ISTP", "0429", "TI-SE"),
    ("INTP", "0430", "TI-NE"),
    ("INFJ", "0431", "NI-FE"),
    ("INFP", "0432", "FI-NE"),
    ("ENTP", "0433", "NE-TI"),
    ("ENFP", "0434", "NE-FI"),
    ("ENTJ", "0435", "TE-NI"),
    ("ESTP", "0436", "SE-TI"),
    ("ESFP", "0437", "SE-FI"),
    ("ISFP", "0438", "FI-SE"),
    ("ESTJ", "0439", "TE-SI"),
    ("ISTJ", "0440", "SI-TE"),
    ("ENFJ", "0441", "FE-NI"),
    ("ESFJ", "0442", "FE-SI"),
    ("ISFJ", "0443", "SI-FE"),
]

SHARED_IMAGES = ("icon", "logo", "primaryLogo", "secondaryLogo", "thumbnail", "strip")
SCALES = ("", "@2x", "@3x")
STRINGS = {
    "en": {
        "CTX_LABEL": "Context", "BRAND_LABEL": "Brand", "APPSTORE_LABEL": "App Store",
        "PRIVACY_LABEL": "Privacy", "CREATED_LABEL": "Created",
        "DISCLAIMER_LABEL": "Disclaimer", "SUPPORT_LABEL": "Contact",
        "DISCLAIMER_TEXT": "Entertainment only; not a psychological assessment.",
    },
    "zh-Hant": {
        "CTX_LABEL": "脈絡", "BRAND_LABEL": "品牌", "APPSTORE_LABEL": "App Store",
        "PRIVACY_LABEL": "隱私權", "CREATED_LABEL": "建立日期",
        "DISCLAIMER_LABEL": "免責聲明", "SUPPORT_LABEL": "聯絡",
        "DISCLAIMER_TEXT": "玩梗用，非心理測驗。",
    },
}


def pass_fields(type_code: str, name: str, generated_at: str) -> dict:
    back = [
        {"key": "disclaimer", "label": "DISCLAIMER_LABEL", "value": "DISCLAIMER_TEXT"},
        {"key": "contact", "label": "SUPPORT_LABEL", "value": CONTACT_EMAIL},
        {"key": "appstore", "label": "APPSTORE_LABEL", "value": APP_STORE_URL},
        {"key": "privacy", "label": "PRIVACY_LABEL", "value": PRIVACY_URL},
        {"key": "created", "label": "CREATED_LABEL", "value": generated_at},
    ]
    return {
        "posterGeneric": {
            "headerFields": [{"key": "types", "label": "", "value": type_code}],
            "primaryFields": [
                {"key": "name", "label": "NAME", "value": name or ""},
                {"key": "type", "label": "TYPE", "value": type_code},
                {"key": "ctx", "label": "CTX_LABEL", "value": "1/3"},
            ],
            "footerFields": [{"key": "brand", "label": "BRAND_LABEL", "value": ORG_NAME}],
            "backFields": back,
        },
        "generic": {
            "primaryFields": [{"key": "name", "label": "NAME", "value": name or ""}],
            "secondaryFields": [{"key": "types", "label": "TYPE", "value": type_code}],
            "auxiliaryFields": [{"key": "ctx", "label": "CTX_LABEL", "value": "1/3"}],
            "backFields": back,
        },
    }


def pass_json(type_code: str, serial: str, name: str = "", generated_at: str = "") -> dict:
    doc = {
        "formatVersion": 1,
        "passTypeIdentifier": PASS_TYPE_ID,
        "teamIdentifier": TEAM_ID,
        "serialNumber": f"FASTMBTI-{type_code}-{serial}",
        "organizationName": ORG_NAME,
        "description": "Result card",
        "backgroundColor": "rgb(250,248,244)",
        "foregroundColor": "rgb(28,26,24)",
        "labelColor": "rgb(90,86,80)",
    }
    doc.update(pass_fields(type_code, name, generated_at))
    return doc


def write_manifest(bundle: Path) -> None:
    manifest = {}
    for path in sorted(bundle.rglob("*")):
        if not path.is_file() or path.name in ("manifest.json", "signature"):
            continue
        rel = path.relative_to(bundle).as_posix()
        manifest[rel] = hashlib.sha1(path.read_bytes()).hexdigest()
    (bundle / "manifest.json").write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )


def copy_images(assets: Path, bundle: Path, type_code: str) -> list[str]:
    copied = []
    sources = [(assets / type_code, "artwork")]
    sources += [(assets, name) for name in SHARED_IMAGES]
    for folder, slot in sources:
        for suffix in SCALES:
            src = folder / f"{slot}{suffix}.png"
            if not src.is_file():
                if slot in ("artwork", "icon"):
                    raise SystemExit(f"Missing required asset: {src}")
                continue
            shutil.copy2(src, bundle / src.name)
            copied.append(src.name)
    return copied


def build_bundle(assets: Path, out: Path, type_code: str, serial: str, name: str = "", generated_at: str = "") -> Path:
    bundle = out / f"{type_code}.pass"
    if bundle.exists():
        shutil.rmtree(bundle)
    bundle.mkdir(parents=True)
    (bundle / "pass.json").write_text(
        json.dumps(pass_json(type_code, serial, name, generated_at), ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    copy_images(assets, bundle, type_code)
    for lang, table in STRINGS.items():
        folder = bundle / "l10n" / f"{lang}.lproj"
        folder.mkdir(parents=True)
        # Apple requires UTF-16 for pass.strings with non-ASCII text.
        (folder / "pass.strings").write_text(
            "".join(f'"{key}" = "{value}";\n' for key, value in table.items()),
            encoding="utf-16",
        )
    write_manifest(bundle)
    return bundle


def sign_bundle(bundle: Path, p12: Path, wwdr: Path) -> None:
    if not os.environ.get("BUILDPASS_PASS_CERTIFICATE_PASSWORD"):
        raise SystemExit("Export BUILDPASS_PASS_CERTIFICATE_PASSWORD before --sign.")
    cmd = [
        "buildpass", "sign", str(bundle),
        "--pass-certificate", str(p12),
        "--wwdr-certificate", str(wwdr),
    ]
    print("+", " ".join(cmd[:4]), "[certificate args hidden]")
    subprocess.run(cmd, check=True)


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--assets", type=Path, default=Path("out/pass_assets"), help="PNG asset root")
    p.add_argument("--out", type=Path, default=Path("out/passes"), help="output directory")
    p.add_argument("--only", help="build only this type code, e.g. INTJ")
    p.add_argument("--name", default="", help="personalize primaryFields with this player name")
    p.add_argument("--generated-at", default="", help="backFields 建立日期；空白則用今天")
    p.add_argument("--sign", action="store_true", help="run buildpass sign on each bundle")
    p.add_argument("--p12", type=Path, help="Pass Type ID .p12 (buildpass)")
    p.add_argument("--wwdr", type=Path, help="Apple WWDR intermediate .cer (buildpass)")
    args = p.parse_args()

    assets = args.assets.expanduser().resolve()
    out = args.out.expanduser().resolve()
    out.mkdir(parents=True, exist_ok=True)
    if args.sign and (not args.p12 or not args.wwdr):
        raise SystemExit("--sign requires --p12 and --wwdr.")

    rows = [row for row in TYPES if not args.only or row[0] == args.only.upper()]
    if not rows:
        raise SystemExit(f"Unknown type: {args.only}")
    generated_at = args.generated_at or __import__("datetime").date.today().isoformat()
    for type_code, serial, functions in rows:
        bundle = build_bundle(assets, out, type_code, serial, args.name, generated_at)
        print(f"{bundle.name}: pass.json + images + l10n + manifest.json")
        if args.sign:
            sign_bundle(bundle, args.p12.expanduser(), args.wwdr.expanduser())


if __name__ == "__main__":
    main()
