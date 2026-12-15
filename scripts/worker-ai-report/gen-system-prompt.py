#!/usr/bin/env python3
"""Generate Worker prompt artifacts from the prompt files.

- prompt-v1.2.md    -> src/system-prompt.txt + src/disclaimer.js
- prompt-v1.2.en.md -> src/system-prompt.en.txt + src/disclaimer.en.js

System prompt = prompt §1 + §4 + §4.1 + §5 (§6 excluded; §6 becomes the
Worker DISCLIAMER constant). Run after editing a prompt file:
python3 gen-system-prompt.py
"""
import json
import pathlib
import re

here = pathlib.Path(__file__).resolve().parent
root = here.parent.parent


def generate(prompt_rel: str, system_out: str, disclaimer_out: str, rules_label: str) -> None:
    path = root / prompt_rel
    md = path.read_text()
    blocks = re.findall(r'```(?:json)?\n(.*?)```', md, re.S)
    assert len(blocks) >= 4, f'{prompt_rel}: expected at least 4 code blocks, got {len(blocks)}'
    system = blocks[0].strip()
    sec4 = md.split('## 4. 欄位規則\n', 1)[1].split('\n## 5.', 1)[0] if '## 4. 欄位規則' in md else md.split('## 4. Field Rules\n', 1)[1].split('\n## 5.', 1)[0]
    sec4 = '\n'.join(l for l in sec4.splitlines() if not l.startswith('###')).strip()
    sec5 = md.split('## 5.', 1)[1].split('\n## 6.', 1)[0].strip()
    # Drop the section title line from sec5 (first line is the heading remainder).
    sec5 = '\n'.join(sec5.splitlines()[1:]).strip()
    out = system + f'\n\n{rules_label}\n' + sec4 + '\n\n' + sec5 + '\n'
    dest = here / 'src' / system_out
    dest.write_text(out)
    print('wrote', dest, 'chars=', len(out))

    disclaimer = blocks[3].strip()
    assert '\n' not in disclaimer, f'{prompt_rel}: disclaimer §6 must be a single line'
    dest2 = here / 'src' / disclaimer_out
    dest2.write_text(
        f"// Generated from {path.name} §6 by gen-system-prompt.py — do not edit by hand.\n"
        f"export const DISCLAIMER = {json.dumps(disclaimer, ensure_ascii=False)};\n"
    )
    print('wrote', dest2, 'chars=', len(disclaimer))


generate('docs/plan/report/ai-report/prompt-v1.2.md', 'system-prompt.txt', 'disclaimer.js', '欄位規則：')
generate('docs/plan/report/ai-report/prompt-v1.2.en.md', 'system-prompt.en.txt', 'disclaimer.en.js', 'Field rules:')
