# -*- coding: utf-8 -*-
"""en v10 驗收。用法：python3 scripts/check_quotes_v10_en.py ESFP"""
import difflib, importlib.util, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TYPES = ["ESFP","ESTP","ISTP","ISFP","ESFJ","ESTJ","ISTJ","ISFJ","ENFJ","ENFP","INFJ","INFP","ENTJ","ENTP","INTJ","INTP"]
SCENES = "交通 吃 買 家事 訊息 聚會 等待 獨處".split()
BAN = ["mbti","myers","cognit","mechanism","projection","boundary","energy","therapy","trauma","inner child","narciss","you should","you must","you need to"]
UK = ["colour","flavour","centre","chilli","neighbour","memorise","organise","realise","recognise","apologise","analyse","defence","offence","licence","practise","programme","cancelled","labelled","travelling","travelled","tyre","lorry","cheque","kerb","jewellery","queueing","trolley"]
WORKPLACE = ["company","boss","colleague","meeting","project","client","performance","office","coworker","supervisor"]
MIN_W, MAX_W, MIN_C, MAX_C = 6, 11, 28, 58


def load(t):
    p = ROOT / "scripts" / ("gen_" + t + "_v10_en.py")
    spec = importlib.util.spec_from_file_location("ge" + t, p)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.ROWS, m.BEHAVIORS


def main(argv):
    t = argv[0] if argv else "ESFP"
    rows, behaviors = load(t)
    errs = []
    for i, (b, sc, x) in enumerate(rows, 1):
        rid = "D%d" % i
        w, c = len(x.split()), len(x)
        if not (MIN_W <= w <= MAX_W):
            errs.append("%s words %d: %s" % (rid, w, x))
        if not (MIN_C <= c <= MAX_C):
            errs.append("%s chars %d: %s" % (rid, c, x))
        if x.count("?") + x.count(".") != 1:
            errs.append("%s terminal punctuation !=1: %s" % (rid, x))
        low = x.lower()
        if not re.search(r"\bi\b", low):
            errs.append("%s no first-person I: %s" % (rid, x))
        if re.search(r"\byou\b", low):
            errs.append("%s contains 'you': %s" % (rid, x))
        for word in BAN + WORKPLACE:
            if word in low:
                errs.append("%s banned '%s': %s" % (rid, word, x))
        for word in UK:
            if re.search(r"\b" + word + r"\w*\b", low):
                errs.append("%s UK spelling '%s': %s" % (rid, word, x))
        if sc not in SCENES:
            errs.append("%s bad scene '%s'" % (rid, sc))
    from collections import Counter
    if len(rows) == 30:
        blocks = [rows]
    elif len(rows) == 60:
        blocks = [rows[i:i+30] for i in (0,30)]
    else:
        blocks = [rows[i:i+30] for i in (0,30,60)]
    for bi, chunk in enumerate(blocks,1):
        if not chunk:
            continue
        sc = Counter(s for _, s, _ in chunk)
        bh = Counter(b for b, _, _ in chunk)
        if len(chunk) != 30:
            errs.append("block %d: %d sentences (need 30)" % (bi, len(chunk)))
        for s, n in sc.items():
            if n > 6:
                errs.append("block %d: scene %s %d>6" % (bi, s, n))
        if len(sc) < 5:
            errs.append("block %d: only %d scenes (<5)" % (bi, len(sc)))
        for b, n in bh.items():
            if n > 4:
                errs.append("block %d: behavior %s %d>4" % (bi, b, n))
        if len(bh) < 8:
            errs.append("block %d: only %d behaviors (<8)" % (bi, len(bh)))
    texts = [x for _, _, x in rows]
    for i in range(len(texts)):
        for j in range(i+1, len(texts)):
            if difflib.SequenceMatcher(None, texts[i], texts[j]).ratio() >= 0.8:
                errs.append("pair sim>=0.8: D%d & D%d" % (i+1, j+1))
    for o in TYPES:
        if o == t:
            continue
        op = ROOT / "scripts" / ("gen_" + o + "_v10_en.py")
        if not op.exists():
            continue
        spec = importlib.util.spec_from_file_location("ge" + o, op)
        mo = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mo)
        for i, x in enumerate(texts):
            for y in (r[2] for r in mo.ROWS):
                if difflib.SequenceMatcher(None, x, y).ratio() >= 0.8:
                    errs.append("cross sim>=0.8 with %s: %s" % (o, x))
    print("%s: %d 句，%d 種行為" % (t, len(rows), len(set(b for b, _, _ in rows))))
    print("violations", len(errs))
    for e in errs[:40]:
        print(" -", e)


if __name__ == "__main__":
    main(sys.argv[1:])
