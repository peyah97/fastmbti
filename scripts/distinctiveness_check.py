# -*- coding: utf-8 -*-
"""型別區辨度檢查。對每句計算：與本型其他句的平均相似度 vs 與最像的他型句相似度。
用法：python3 scripts/distinctiveness_check.py
產出：out/blind_test/distinctiveness.json + .md 摘要
"""
import difflib, json, pathlib, importlib.util

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "out" / "blind_test"
TYPES = ["ESFP","ESTP","ISTP","ISFP","ESFJ","ESTJ","ISTJ","ISFJ","ENFJ","ENFP","INFJ","INFP","ENTJ","ENTP","INTJ","INTP"]


def load(t):
    spec = importlib.util.spec_from_file_location("g"+t, ROOT/"scripts"/("gen_"+t+"_v10.py"))
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    return [x for _,_,x in m.ROWS]


def sim(a,b):
    return difflib.SequenceMatcher(None, a, b).ratio()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pools = {t: load(t) for t in TYPES}
    # per sentence: own-pool nearest (excluding self) vs other-pool nearest
    report = []
    weak = []
    for t in TYPES:
        own = pools[t]
        others = {o: pools[o] for o in TYPES if o != t}
        for i, s in enumerate(own):
            own_nearest = max((sim(s, o) for j,o in enumerate(own) if j != i), default=0.0)
            other_best = None; other_val = 0.0
            for o, pool in others.items():
                v = max(sim(s, x) for x in pool)
                if v > other_val:
                    other_val = v; other_best = o
            flag = (other_val > own_nearest + 0.1) or (other_val >= 0.7)
            rec = {"type":t,"idx":i+1,"sentence":s,"own_nearest":round(own_nearest,3),
                   "other_best":other_best,"other_val":round(other_val,3),"flag":flag}
            report.append(rec)
            if flag:
                weak.append(rec)
    (OUT/"distinctiveness.json").write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    # markdown summary
    lines = ["# 型別區辨度檢查", "", "弱句定義：與他型最像句的相似度 ≥ 本型內最像句，或 ≥ 0.6。", ""]
    lines.append("弱句總數：%d / %d" % (len(weak), len(report)))
    lines.append("")
    from collections import Counter
    lines.append("按型弱句數：")
    c = Counter(w["type"] for w in weak)
    for t in TYPES:
        lines.append("- %s: %d" % (t, c.get(t,0)))
    lines.append("")
    lines.append("## 弱句清單")
    for w in weak:
        lines.append("- [%s D%d] %s  (本型%.2f / 他型%s %.2f)" % (w["type"], w["idx"], w["sentence"], w["own_nearest"], w["other_best"], w["other_val"]))
    (OUT/"distinctiveness.md").write_text("\n".join(lines), encoding="utf-8")
    print("weak:", len(weak), "/", len(report))
    print("wrote", OUT/"distinctiveness.md")


if __name__ == "__main__":
    main()
