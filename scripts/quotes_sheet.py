# -*- coding: utf-8 -*-
"""句子檢查表：把 16 型的 365 天句子輸出成人看的 Markdown。

用法
  python3 scripts/quotes_sheet.py                 # 全部型，輸出 out/review/
  python3 scripts/quotes_sheet.py INTJ ESFP       # 指定型
  python3 scripts/quotes_sheet.py --sample        # 每型抽 3 句（誅心/場景 OS/反常識各一）
  python3 scripts/quotes_sheet.py --days 11 40    # 只看某段日號

輸出
  out/review/index.md         16 型總表（重複率、開頭骨架、長度）
  out/review/<TYPE>.md        每型逐句表，30 天一段
  out/review/sample.md        --sample 的 48 句清單
"""

import html
import json
import pathlib
import re
import sys
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAN = ROOT / "docs" / "plan"
OUT = ROOT / "out" / "review"
SCENES = ["交通", "吃", "買", "家事", "訊息", "聚會", "等待", "獨處"]
KINDS = ["誅心", "場景 OS", "反常識"]


def load():
    zh = json.loads((PLAN / "quotes365.zh-Hant.json").read_text(encoding="utf-8"))
    en = json.loads((PLAN / "quotes365.en.json").read_text(encoding="utf-8"))
    zmap = {(r["type"], r["day"]): r for r in zh}
    emap = {(r["type"], r["day"]): r for r in en}
    return zmap, emap


def grams(text, n=4):
    body = text[:-1]
    return [body[i:i + n] for i in range(len(body) - n + 1)]


def stats(rows):
    g = Counter()
    for r in rows:
        g.update(grams(r["text"]))
    repeat_rate = sum(1 for v in g.values() if v > 1) / len(g) if g else 0
    heads = Counter(r["text"][:6] for r in rows)
    kinds = Counter(r["kind"] for r in rows)
    scenes = Counter(r["scene"] for r in rows if r["kind"] == "場景 OS")
    return {
        "gram_rate": repeat_rate,
        "top_grams": g.most_common(5),
        "top_heads": heads.most_common(3),
        "kinds": kinds,
        "scenes": scenes,
        "chars": (min(r["chars"] for r in rows), max(r["chars"] for r in rows)),
    }


def sheet(t, zmap, emap, days=None):
    rows = sorted((r for (tt, _), r in zmap.items() if tt == t), key=lambda r: r["day"])
    if days:
        rows = [r for r in rows if days[0] <= r["day"] <= days[1]]
    s = stats(rows)
    out = [f"# {t} — 365 天句子檢查表", ""]
    out.append(f"- 句數：{len(rows)}；字數：{s['chars'][0]}–{s['chars'][1]}")
    out.append(f"- 4-gram 重複率：{s['gram_rate']:.0%}（門檻 20%）")
    out.append("- 類型：" + "／".join(f"{k} {s['kinds'][k]}" for k in KINDS if s["kinds"][k]))
    out.append("- 場景：" + "／".join(f"{k} {s['scenes'][k]}" for k in SCENES if s["scenes"][k]))
    top = "、".join(f"「{g}」×{c}" for g, c in s["top_grams"][:3])
    out.append(f"- 最常重複片段：{top}")
    heads = "、".join(f"「{h}」×{c}" for h, c in s["top_heads"])
    out.append(f"- 最常見開頭：{heads}")
    out.append("")
    out.append("| Day | 類型 | 場景 | zh-Hant | en |")
    out.append("|---|---|---|---|---|")
    for r in rows:
        e = emap.get((t, r["day"]), {})
        out.append(f"| {r['day']} | {r['kind']} | {r['scene']} | {r['text']} | {e.get('text', '')} |")
        if r["day"] % 30 == 0:
            out.append("")
            out.append(f"> ── 30 天塊結束（D{r['day']}）──")
            out.append("")
    return "\n".join(out) + "\n"


def index(all_stats):
    out = ["# 16 型句子總表", "", "| 型 | 句數 | 4-gram | 最常重複 | 最常見開頭 | 字數 |", "|---|---|---|---|---|---|"]
    for t, s in all_stats:
        top = "、".join(f"「{g}」×{c}" for g, c in s["top_grams"][:2])
        head = s["top_heads"][0]
        out.append(f"| {t} | {sum(s['kinds'].values())} | {s['gram_rate']:.0%} | {top} | 「{head[0]}」×{head[1]} | {s['chars'][0]}–{s['chars'][1]} |")
    out.append("")
    out.append("> 4-gram 重複率＝重複出現的 4 字片段／全部片段；門檻 20%。")
    out.append("> 逐句表在 `<TYPE>.md`；抽樣在 `sample.md`。")
    return "\n".join(out) + "\n"


def sample(types, zmap, emap):
    out = ["# 每型 3 句抽樣（本人確認用）", "",
           "每型各取誅心、場景 OS、反常識一句，日號就近 D90／D180／D270。", ""]
    targets = {"誅心": 90, "場景 OS": 180, "反常識": 270}
    for t in types:
        out.append(f"## {t}")
        out.append("")
        for k in KINDS:
            rows = [r for (tt, _), r in zmap.items() if tt == t and r["kind"] == k]
            r = min(rows, key=lambda x: abs(x["day"] - targets[k]))
            e = emap[(t, r["day"])]["text"]
            out.append(f"- D{r['day']}（{k}／{r['scene']}）：{r['text']}")
            out.append(f"  - {e}")
        out.append("")
    return "\n".join(out) + "\n"


def page(title, body, search=False):
    box = ('<input id="q" class="q" type="search" placeholder="搜尋句子、場景、日號…">'
           if search else "")
    script = """<script>
const q = document.getElementById('q');
if (q) q.addEventListener('input', () => {
  const v = q.value.toLowerCase();
  document.querySelectorAll('tbody tr').forEach(tr => {
    tr.style.display = tr.textContent.toLowerCase().includes(v) ? '' : 'none';
  });
});
</script>""" if search else ""
    return f"""<!doctype html>
<html lang="zh-Hant">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(title)}</title>
<style>
:root {{ color-scheme: light dark; }}
body {{ font: 15px/1.55 -apple-system, "Helvetica Neue", sans-serif;
  max-width: 1080px; margin: 2rem auto; padding: 0 1rem; }}
h1 {{ font-size: 1.35rem; }}
a {{ color: #0a66c2; }}
table {{ border-collapse: collapse; width: 100%; margin: .8rem 0 2rem; }}
th, td {{ border-bottom: 1px solid #8884; padding: .42rem .5rem;
  text-align: left; vertical-align: top; }}
th {{ position: sticky; top: 0; background: Canvas; }}
td.n {{ white-space: nowrap; font-variant-numeric: tabular-nums; }}
.k {{ white-space: nowrap; font-size: .85em; }}
.q {{ width: 100%; box-sizing: border-box; padding: .5rem .7rem;
  margin: .4rem 0 1rem; font-size: 1rem; }}
.meta li {{ margin: .15rem 0; }}
.sep td {{ color: #888; font-size: .85em; padding-top: 1.1rem; }}
</style>
<body>
{box}
{body}
{script}
</body>
</html>
"""


def sheet_html(t, zmap, emap, days=None):
    rows = sorted((r for (tt, _), r in zmap.items() if tt == t), key=lambda r: r["day"])
    if days:
        rows = [r for r in rows if days[0] <= r["day"] <= days[1]]
    s = stats(rows)
    top = "、".join(f"「{g}」×{c}" for g, c in s["top_grams"][:3])
    heads = "、".join(f"「{h}」×{c}" for h, c in s["top_heads"])
    meta = [
        f"句數 {len(rows)}",
        f"字數 {s['chars'][0]}–{s['chars'][1]}",
        f"4-gram 重複率 {s['gram_rate']:.0%}（門檻 20%）",
        "類型 " + "／".join(f"{k}{s['kinds'][k]}" for k in KINDS if s["kinds"][k]),
        "場景 " + "／".join(f"{k}{s['scenes'][k]}" for k in SCENES if s["scenes"][k]),
        f"最常重複片段 {top}",
        f"最常見開頭 {heads}",
    ]
    items = "".join(f"<li>{html.escape(m)}</li>" for m in meta)
    body = [f'<h1>{t} — 365 天句子檢查表</h1>',
            f'<p><a href="index.html">← 回總表</a></p><ul class="meta">{items}</ul>',
            '<table><thead><tr><th>Day</th><th>類型</th><th>場景</th>'
            '<th>zh-Hant</th><th>en</th></tr></thead><tbody>']
    for r in rows:
        e = emap.get((t, r["day"]), {}).get("text", "")
        body.append(
            f'<tr><td class="n">{r["day"]}</td><td class="k">{r["kind"]}</td>'
            f'<td class="k">{r["scene"]}</td><td>{html.escape(r["text"])}</td>'
            f'<td>{html.escape(e)}</td></tr>')
        if r["day"] % 30 == 0:
            body.append(f'<tr class="sep"><td colspan="5">── 30 天塊結束（D{r["day"]}）──</td></tr>')
    body.append("</tbody></table>")
    return page(f"{t} 句子檢查表", "\n".join(body), search=True)


def index_html(all_stats):
    rows = "".join(
        f'<tr><td><a href="{t}.html">{t}</a></td><td class="n">{sum(s["kinds"].values())}</td>'
        f'<td class="n">{s["gram_rate"]:.0%}</td>'
        f'<td>{html.escape("、".join(f"「{g}」×{c}" for g, c in s["top_grams"][:2]))}</td>'
        f'<td>{html.escape(s["top_heads"][0][0])}×{s["top_heads"][0][1]}</td>'
        f'<td class="n">{s["chars"][0]}–{s["chars"][1]}</td></tr>'
        for t, s in all_stats)
    body = f"""<h1>16 型句子總表</h1>
<p>點型號看逐句表（zh／en 並排，30 天一段）。4-gram 重複率是機械指標，門檻 20%。</p>
<table><thead><tr><th>型</th><th>句數</th><th>4-gram</th><th>最常重複</th>
<th>最常見開頭</th><th>字數</th></tr></thead><tbody>{rows}</tbody></table>"""
    return page("16 型句子總表", body)


def main(argv):
    zmap, emap = load()
    types = sorted({t for t, _ in zmap})
    want = [a for a in argv if not a.startswith("--") and re.fullmatch(r"[A-Z]{4}", a)]
    if want:
        types = [t for t in types if t in want]
    days = None
    if "--days" in argv:
        i = argv.index("--days")
        days = (int(argv[i + 1]), int(argv[i + 2]))
    OUT.mkdir(parents=True, exist_ok=True)
    if "--sample" in argv:
        (OUT / "sample.md").write_text(sample(types, zmap, emap), encoding="utf-8")
        print("wrote", OUT / "sample.md")
        return
    all_stats = []
    for t in types:
        rows = sorted((r for (tt, _), r in zmap.items() if tt == t), key=lambda r: r["day"])
        (OUT / f"{t}.md").write_text(sheet(t, zmap, emap, days), encoding="utf-8")
        all_stats.append((t, stats(rows)))
    (OUT / "index.md").write_text(index(all_stats), encoding="utf-8")
    if "--html" in argv:
        for t in types:
            (OUT / f"{t}.html").write_text(sheet_html(t, zmap, emap, days), encoding="utf-8")
        (OUT / "index.html").write_text(index_html(all_stats), encoding="utf-8")
        print("wrote", len(types) + 1, "html files to", OUT)
        return
    print("wrote", len(types) + 1, "files to", OUT)


if __name__ == "__main__":
    main(sys.argv[1:])
