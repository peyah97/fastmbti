# -*- coding: utf-8 -*-
"""人工複核表產生器。python3 scripts/human_review_gen.py
每型選 3 句（本型內相似度最高 = 最具代表性），產出評分表。"""
import json, pathlib, importlib.util, html

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "out" / "human_review"
TYPES = ["ESFP","ESTP","ISTP","ISFP","ESFJ","ESTJ","ISTJ","ISFJ","ENFJ","ENFP","INFJ","INFP","ENTJ","ENTP","INTJ","INTP"]


def load(t):
    spec = importlib.util.spec_from_file_location("g"+t, ROOT/"scripts"/("gen_"+t+"_v10.py"))
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    return [(b, sc, x) for b, sc, x in m.ROWS]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # load distinctiveness to pick top-3 by own_nearest per type
    dist = json.loads((ROOT/"out"/"blind_test"/"distinctiveness.json").read_text(encoding="utf-8"))
    by_type = {}
    for r in dist:
        by_type.setdefault(r["type"], []).append(r)
    all_html_parts = []
    summary = []
    for t in TYPES:
        rows = load(t)
        recs = sorted(by_type[t], key=lambda r: -r["own_nearest"])[:3]
        picked = [(r["idx"], rows[r["idx"]-1], r["own_nearest"]) for r in recs]
        summary.append((t, picked))
        trs = []
        for idx, (b, sc, x), on in picked:
            trs.append('<tr><td class="n">%d</td><td class="k">%s</td><td class="k">%s</td><td>%s</td><td class="rate">□1 □2 □3 □4 □5</td></tr>'
                       % (idx, html.escape(b), html.escape(sc), html.escape(x)))
        page = (
            "<!doctype html><html lang='zh-Hant'><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>"
            "<title>" + t + " 人工複核</title>"
            "<style>body{font:15px/1.6 -apple-system,sans-serif;max-width:800px;margin:2rem auto;padding:0 1rem}"
            "table{border-collapse:collapse;width:100%}th,td{border-bottom:1px solid #8884;padding:.45rem .5rem;vertical-align:top}"
            "td.n{white-space:nowrap;font-variant-numeric:tabular-nums}td.k{white-space:nowrap}"
            ".rate{white-space:nowrap;font-size:.9rem;color:#888}.muted{color:#888;font-size:.9rem}</style>"
            "<body><h1>" + t + " — 3 句人工複核</h1>"
            "<p class='muted'>請該型本人閱讀每句，評分 1–5：5 = 「這就是我」。目標：至少 3 句拿 5 分。</p>"
            "<table><thead><tr><th>#</th><th>行為</th><th>場景</th><th>句子</th><th>評分</th></tr></thead><tbody>" + "".join(trs) + "</tbody></table>"
            "<p class='muted'>受測者型別：" + t + "　姓名：________　日期：________</p>"
            "</body></html>"
        )
        (OUT / ("%s.html" % t)).write_text(page, encoding="utf-8")
    # index
    idx_rows = []
    for t, picked in summary:
        sents = " / ".join(html.escape(p[1][2][:14]+"…") for p in picked)
        idx_rows.append("<tr><td><b>%s</b></td><td>%s</td></tr>" % (t, sents))
    index = (
        "<!doctype html><html lang='zh-Hant'><meta charset='utf-8'><title>人工複核總表</title>"
        "<style>body{font:15px/1.6 -apple-system,sans-serif;max-width:900px;margin:2rem auto;padding:0 1rem}"
        "table{border-collapse:collapse;width:100%}th,td{border-bottom:1px solid #8884;padding:.45rem .5rem}"
        "a{color:inherit}</style>"
        "<body><h1>16 型 × 3 句人工複核</h1>"
        "<p>每型一份評分表，需該型本人填寫。</p>"
        "<table><thead><tr><th>型別</th><th>3 句預覽</th></tr></thead><tbody>" + "".join(idx_rows) + "</tbody></table>"
        "</body></html>"
    )
    (OUT / "index.html").write_text(index, encoding="utf-8")
    print("wrote", OUT, "16 files + index")


if __name__ == "__main__":
    main()
