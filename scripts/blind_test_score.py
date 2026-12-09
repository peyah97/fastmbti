# -*- coding: utf-8 -*-
"""盲測評分。用法：python3 scripts/blind_test_score.py <answers.json> [answer_key.json]"""
import json, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_KEY = ROOT / "out" / "blind_test" / "answer_key.json"


def score(answer_path, key_path=DEFAULT_KEY):
    ans = json.loads(pathlib.Path(answer_path).read_text(encoding="utf-8"))
    keydata = json.loads(pathlib.Path(key_path).read_text(encoding="utf-8"))
    key = keydata["key"]
    meta = keydata["meta"]
    answers = ans["answers"]
    total = 0
    top1 = 0
    top3 = 0
    top3_possible = 0
    by_type = {}
    misses = []
    for bid, truth in key.items():
        total += 1
        pick = answers.get(bid, [])
        if not pick:
            misses.append((bid, truth, [])); continue
        if pick[0] == truth:
            top1 += 1
        if truth in pick[:3]:
            top3 += 1
        if len(pick) >= 2:
            top3_possible += 1
        bt = by_type.setdefault(truth, {"n":0,"top1":0,"top3":0})
        bt["n"] += 1
        if pick and pick[0] == truth:
            bt["top1"] += 1
        if truth in pick[:3]:
            bt["top3"] += 1
        if not (pick and pick[0] == truth):
            misses.append((bid, truth, pick))
    print("rater:", ans.get("rater"), "type:", ans.get("rater_type"))
    print("total items:", total, "answered:", len(answers))
    print("top-1: %d/%d = %.1f%%  (門檻 40%%)" % (top1, total, 100*top1/total))
    print("top-3: %d/%d = %.1f%%  (門檻 70%%)" % (top3, total, 100*top3/total))
    print()
    print("%-6s %4s %6s %6s %6s %6s" % ("type","n","top1","top1%","top3","top3%"))
    for t in sorted(by_type):
        b = by_type[t]
        print("%-6s %4d %6d %5.1f%% %6d %5.1f%%" % (t, b["n"], b["top1"], 100*b["top1"]/b["n"], b["top3"], 100*b["top3"]/b["n"]))
    print()
    print("misses (top1 wrong):", len(misses))
    # save miss list
    out = ROOT / "out" / "blind_test" / ("misses_" + (ans.get("rater") or "anon") + ".json")
    out.write_text(json.dumps([{"bid":b,"truth":t,"pick":p} for b,t,p in misses], ensure_ascii=False, indent=2), encoding="utf-8")
    print("miss list ->", out)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("usage: python3 scripts/blind_test_score.py <answers.json> [key.json]")
        sys.exit(1)
    score(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else DEFAULT_KEY)
