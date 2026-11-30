# -*- coding: utf-8 -*-
"""補覆蓋組裝：把各型 gen_<TYPE>.py 的 ZH/EN list 合併進 365 池。

只處理 D11–D365；D1–10 種子不變。可重複執行（先砍該型 D>=11 再插入）。
用法：python3 scripts/assemble_coverage.py [TYPE ...]
不給 TYPE 時用全部 12 型。
"""
import importlib.util
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAN = ROOT / "docs" / "plan"
SCRIPTS = ROOT / "scripts"
ALL = ["INFJ", "INFP", "ENFJ", "ENFP", "ISTJ", "ISFJ",
       "ESTJ", "ESFJ", "ISTP", "ISFP", "ESTP", "ESFP"]


def load_gen(t):
    path = SCRIPTS / f"gen_{t}.py"
    spec = importlib.util.spec_from_file_location(f"gen_{t}", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    zh, en = mod.ZH, mod.EN
    assert len(zh) == 355 and len(en) == 355, (t, len(zh), len(en))
    for a, b in zip(zh, en):
        assert (a[0], a[1]) == (b[0], b[1]), (t, a, b)
    return zh, en


def main(types):
    zh_rows = json.loads((PLAN / "quotes365.zh-Hant.json").read_text(encoding="utf-8"))
    en_rows = json.loads((PLAN / "quotes365.en.json").read_text(encoding="utf-8"))
    for t in types:
        zh, en = load_gen(t)
        for rows, lang, batch in ((zh_rows, "zh-Hant", zh), (en_rows, "en", en)):
            rows[:] = [r for r in rows if not (r["type"] == t and r["day"] >= 11)]
            for i, (kind, scene, text) in enumerate(batch):
                d = 11 + i
                rid = f"{lang}.{t}.{d:03d}" if lang == "zh-Hant" else f"{lang}.{t}.{d:02d}"
                rows.append({
                    "id": rid, "lang": lang, "type": t, "day": d,
                    "kind": kind, "scene": scene, "text": text,
                    "chars": len(text), "words": len(text.split()),
                })
        print(t, "merged")
    for path, rows in ((PLAN / "quotes365.zh-Hant.json", zh_rows),
                       (PLAN / "quotes365.en.json", en_rows)):
        rows.sort(key=lambda r: (r["type"], r["day"]))
        path.write_text(json.dumps(rows, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(path.name, len(rows))


if __name__ == "__main__":
    main(sys.argv[1:] or ALL)
