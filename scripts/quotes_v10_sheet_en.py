# -*- coding: utf-8 -*-
"""en v10 檢查表（HTML）。用法：python3 scripts/quotes_v10_sheet_en.py ESFP"""
import html, importlib.util, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "out" / "review" / "v10" / "en"


def load(t):
    spec = importlib.util.spec_from_file_location("ge" + t, ROOT / "scripts" / ("gen_" + t + "_v10_en.py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.ROWS, m.BEHAVIORS


def main(argv):
    t = argv[0] if argv else "ESFP"
    rows, behaviors = load(t)
    OUT.mkdir(parents=True, exist_ok=True)
    btable = "".join("<tr><td><b>%s</b></td><td>%s</td></tr>" % (k, html.escape(v)) for k, v in behaviors.items())
    body = "".join("<tr><td class='n'>%d</td><td class='k'>%s</td><td class='k'>%s</td><td>%s</td><td class='n'>%d</td></tr>"
                   % (i+1, b, html.escape(s), html.escape(x), len(x.split())) for i, (b, s, x) in enumerate(rows))
    page = ("<!doctype html><html lang='en'><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>"
            "<title>" + t + " — quotes v10 EN 校準</title>"
            "<style>body{font:15px/1.6 -apple-system,sans-serif;max-width:900px;margin:2rem auto;padding:0 1rem}"
            "table{border-collapse:collapse;width:100%;margin:1rem 0 2rem}th,td{border-bottom:1px solid #8884;padding:.45rem .5rem;vertical-align:top}"
            "td.n{white-space:nowrap;font-variant-numeric:tabular-nums}td.k{white-space:nowrap}.muted{color:#888;font-size:.9rem}</style>"
            "<body><h1>" + t + " — quotes v10 EN 校準（" + str(len(rows)) + " 句）</h1>"
            "<p class='muted'>每句一個行為簽名；閱讀時問自己「這就是我」。</p>"
            "<h2>行為簽名表</h2><table>" + btable + "</table>"
            "<h2>句子</h2><table><thead><tr><th>#</th><th>行為</th><th>場景</th><th>句子</th><th>詞數</th></tr></thead><tbody>" + body + "</tbody></table>"
            "</body></html>")
    path = OUT / ("%s.html" % t)
    path.write_text(page, encoding="utf-8")
    print("wrote", path)


if __name__ == "__main__":
    main(sys.argv[1:])
