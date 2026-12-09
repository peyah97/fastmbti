# -*- coding: utf-8 -*-
"""blind test generator. run: python3 scripts/blind_test_gen.py"""
import csv, json, random, pathlib, importlib.util, html

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "out" / "blind_test"
TYPES = ["ESFP","ESTP","ISTP","ISFP","ESFJ","ESTJ","ISTJ","ISFJ","ENFJ","ENFP","INFJ","INFP","ENTJ","ENTP","INTJ","INTP"]
SEED = 20261209


def load(t):
    spec = importlib.util.spec_from_file_location("g"+t, ROOT/"scripts"/("gen_"+t+"_v10.py"))
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m.ROWS


def sample():
    rng = random.Random(SEED)
    items = []
    for t in TYPES:
        rows = load(t)
        chosen = []
        for a,b,q in [(0,30,7),(30,60,7),(60,90,6)]:
            chosen.extend(rng.sample(range(a,b), q))
        for idx in chosen:
            beh, sc, x = rows[idx]
            items.append({"type":t,"block":(idx//30)+1,"behavior":beh,"scene":sc,"sentence":x})
    rng.shuffle(items)
    for i,it in enumerate(items,1):
        it["blind_id"] = "BT%03d"%i
    return items


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    items = sample()
    with (OUT/"blind_test.csv").open("w",newline="",encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["blind_id","sentence","choice1","choice2","choice3","rater_type","notes"])
        for it in items:
            w.writerow([it["blind_id"],it["sentence"],"","","","",""])
    key = {it["blind_id"]:it["type"] for it in items}
    meta = {it["blind_id"]:{"type":it["type"],"block":it["block"],"behavior":it["behavior"],"scene":it["scene"]} for it in items}
    (OUT/"answer_key.json").write_text(json.dumps({"key":key,"meta":meta},ensure_ascii=False,indent=2),encoding="utf-8")
    info = {"seed":SEED,"total":len(items),"by_type":{t:sum(1 for it in items if it["type"]==t) for t in TYPES}}
    (OUT/"sample_info.json").write_text(json.dumps(info,ensure_ascii=False,indent=2),encoding="utf-8")

    opts = "".join('<option value="%s">%s</option>'%(t,t) for t in TYPES)
    blank = '<option value="">—</option>'
    rows = []
    for it in items:
        bid = html.escape(it["blind_id"]); sent = html.escape(it["sentence"])
        rows.append('<tr><td class="id">%s</td><td class="sent">%s</td>'
                    '<td><select data-bid="%s" data-r="1">%s%s</select></td>'
                    '<td><select data-bid="%s" data-r="2">%s%s</select></td>'
                    '<td><select data-bid="%s" data-r="3">%s%s</select></td></tr>'
                    %(bid,sent,bid,blank,opts,bid,blank,opts,bid,blank,opts))
    n = len(items)
    js = """
function countFilled(){let n=0;document.querySelectorAll('select[data-r="1"]').forEach(function(s){if(s.value)n++;});
document.getElementById('prog').textContent='已填 '+n+' / %d';}
document.addEventListener('change',countFilled);
function collect(){const out={rater:document.getElementById('rater').value,rater_type:document.getElementById('ratertype').value,answers:{}};
document.querySelectorAll('select[data-r="1"]').forEach(function(s){const bid=s.dataset.bid;const v1=s.value;
const v2=document.querySelector('select[data-bid="'+bid+'"][data-r="2"]').value;
const v3=document.querySelector('select[data-bid="'+bid+'"][data-r="3"]').value;
out.answers[bid]=[v1,v2,v3].filter(function(x){return x;});});return out;}
function downloadAnswers(){const data=collect();const blob=new Blob([JSON.stringify(data,null,2)],{type:'application/json'});
const a=document.createElement('a');a.href=URL.createObjectURL(blob);
a.download='blind_answers_'+(data.rater||'anon')+'.json';a.click();}
""" % n
    page = (
        '<!doctype html><html lang="zh-Hant"><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        '<title>MBTI v10 盲測</title>'
        '<style>body{font:14px/1.5 -apple-system,sans-serif;max-width:1100px;margin:1.5rem auto;padding:0 1rem}'
        'table{border-collapse:collapse;width:100%}th,td{border-bottom:1px solid #8884;padding:.35rem .4rem;vertical-align:top}'
        'th{background:Canvas;position:sticky;top:0}.id{white-space:nowrap;font-weight:600}'
        '.sent{line-height:1.6}select{font:inherit}'
        '.bar{position:sticky;top:0;background:Canvas;padding:.6rem 0;border-bottom:1px solid #8884;z-index:5;display:flex;gap:.6rem;flex-wrap:wrap;align-items:center}'
        '.bar input{font:inherit;padding:.3rem .5rem}button{font:inherit;padding:.35rem .7rem;cursor:pointer}'
        '.progress{font-size:.85rem;color:#888}</style>'
        '<body><h1>MBTI v10 盲測：句子 → 型別（16 選 1）</h1>'
        '<p class="muted">共 ' + str(n) + ' 句。第1選擇必填；第2/3 選填（填了可評 top-3）。</p>'
        '<div class="bar"><label>受測者：<input id="rater" placeholder="名字"></label>'
        '<label>你的型別：<select id="ratertype"><option value="">—</option>' + opts + '</select></label>'
        '<button onclick="downloadAnswers()">下載答案 JSON</button>'
        '<span class="progress" id="prog">已填 0 / ' + str(n) + '</span></div>'
        '<table><thead><tr><th>#</th><th>句子（無型別）</th><th>第1</th><th>第2（選填）</th><th>第3（選填）</th></tr></thead>'
        '<tbody>' + "".join(rows) + '</tbody></table>'
        '<script>' + js + '</script></body></html>'
    )
    (OUT/"blind_test.html").write_text(page,encoding="utf-8")
    print("items:",len(items),"->",OUT)


if __name__ == "__main__":
    main()
