# -*- coding: utf-8 -*-
"""quotes v10 檢查表（HTML）。

用法：python3 scripts/quotes_v10_sheet.py ESFP
輸出：out/review/v10/<TYPE>.html
"""

import html
import importlib.util
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "out" / "review" / "v10"


def load(t):
    path = ROOT / "scripts" / f"gen_{t}_v10.py"
    spec = importlib.util.spec_from_file_location(f"g{t}", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.ROWS, mod.BEHAVIORS


def main(argv):
    t = argv[0] if argv else "ESFP"
    rows, behaviors = load(t)
    OUT.mkdir(parents=True, exist_ok=True)
    scenes = "交通 吃 買 家事 訊息 聚會 等待 獨處".split()
    from collections import Counter, defaultdict
    mat = defaultdict(Counter)
    for b, sc, _ in rows:
        mat[b][sc] += 1
    mheader = "<tr><th>行為</th>" + "".join(f"<th>{html.escape(sc)}</th>" for sc in scenes) + "<th>合計</th></tr>"
    mrows = "".join(
        "<tr><td class='k'><b>" + b + "</b></td>"
        + "".join(f"<td class='n'>{mat[b].get(sc, 0)}</td>" for sc in scenes)
        + f"<td class='n'>{sum(mat[b].values())}</td></tr>"
        for b in sorted(mat))
    mtotal = "<tr><td class='k'><b>合計</b></td>" + "".join(
        f"<td class='n'>{sum(mat[b].get(sc, 0) for b in mat)}</td>" for sc in scenes) + f"<td class='n'>{len(rows)}</td></tr>"
    matrix_table = "<table><thead>" + mheader + "</thead><tbody>" + mrows + mtotal + "</tbody></table>"
    btable = "".join(
        f"<tr><td><b>{k}</b></td><td>{html.escape(v)}</td></tr>"
        for k, v in behaviors.items())
    body = "".join(
        f"<tr><td class='n'>{i + 1}</td><td class='k'>{b}</td>"
        f"<td class='k'>{html.escape(s)}</td><td>{html.escape(x)}</td></tr>"
        for i, (b, s, x) in enumerate(rows))
    page = f"""<!doctype html>
<html lang="zh-Hant">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{t} — quotes v10 校準</title>
<style>
:root {{ color-scheme: light dark; }}
body {{ font: 15px/1.6 -apple-system, "Helvetica Neue", sans-serif;
  max-width: 900px; margin: 2rem auto; padding: 0 1rem; }}
table {{ border-collapse: collapse; width: 100%; margin: 1rem 0 2rem; }}
th, td {{ border-bottom: 1px solid #8884; padding: .45rem .5rem;
  text-align: left; vertical-align: top; }}
th {{ background: Canvas; }}
td.n {{ white-space: nowrap; font-variant-numeric: tabular-nums; }}
td.k {{ white-space: nowrap; }}
h2 {{ font-size: 1.05rem; margin-top: 2rem; }}
.muted {{ color: #888; }}
</style>
<body>
<h1>{t} — quotes v10 校準（90 句）</h1>
<p class="muted">每句一個行為簽名；閱讀時問自己「這是不是我」。舊 v9 句子未動。</p>
<h2>行為簽名表</h2>
<table>{btable}</table>
<h2>行為 × 微場景 矩陣</h2>
<p class="muted">列 = 行為簽名，欄 = 微場景；數字為該格句子數。每 30 句塊上限 6、至少 5 種場景。</p>
{matrix_table}
<h2>90 句</h2>
<table>
<thead><tr><th>#</th><th>行為</th><th>場景</th><th>句子</th></tr></thead>
<tbody>{body}</tbody>
</table>
</body>
</html>
"""
    path = OUT / f"{t}.html"
    path.write_text(page, encoding="utf-8")
    print("wrote", path)


if __name__ == "__main__":
    main(sys.argv[1:])
