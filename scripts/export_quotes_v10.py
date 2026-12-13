# -*- coding: utf-8 -*-
"""匯出 v10 quotes JSON 供 App/Widget 使用。
用法：python3 scripts/export_quotes_v10.py
輸出：FastMBTI/Sources/FastMBTICore/Resources/quotes.json
形狀：{型別: {"zh": [90句], "en": [90句]}}，陣列 index = dayIndex（0-89）。
"""
import importlib.util, json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
TYPES = ["ESFP","ESTP","ISTP","ISFP","ESFJ","ESTJ","ISTJ","ISFJ","ENFJ","ENFP","INFJ","INFP","ENTJ","ENTP","INTJ","INTP"]
OUT = ROOT / "FastMBTI" / "Sources" / "FastMBTICore" / "Resources" / "quotes.json"


def load(t, en=False):
    suffix = "_v10_en.py" if en else "_v10.py"
    p = ROOT / "scripts" / ("gen_" + t + suffix)
    spec = importlib.util.spec_from_file_location("g" + t + ("en" if en else ""), p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.ROWS


def main():
    out = {}
    for t in TYPES:
        zh = [x for _, _, x in load(t)]
        en = [x for _, _, x in load(t, en=True)]
        assert len(zh) == 90 and len(en) == 90, (t, len(zh), len(en))
        assert all(s.strip() for s in zh + en), t
        out[t] = {"zh": zh, "en": en}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print("wrote", OUT, "types", len(out), "sentences", sum(len(v["zh"]) + len(v["en"]) for v in out.values()))


if __name__ == "__main__":
    main()
