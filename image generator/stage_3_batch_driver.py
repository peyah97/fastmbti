#!/usr/bin/env python3
"""Stage 3 batch driver: Safari + Google Flow (osascript).

Per combo: fill prompt (prefix + @mention chip + suffix), submit via
focused generate button + Return, wait for completion, download tile 0
(first of the x2 pair), rename to out/stage3_matrix/{s3}/MBTI_{present}x{past}x{s3}.jpg.
Skips combos whose output already exists (resumable).
Stops on usage-limit / repeated failure. Log: /tmp/stage3_progress.log
Usage: python3 stage_3_batch_driver.py [--limit N] [--start-at-s3 INTJ]
"""
import subprocess, time, os, glob, re, sys, shutil

ROOT = '/Users/pey/Antigravity/fastmbti'
PROJECT_SUBSTR = '2c51c346'  # new account project (2026-12-17); change when account/project changes
RUNJS = '/tmp/flow_runjs3.scpt'
LOG = '/tmp/stage3_progress.log'
DOWNLOADS = os.path.expanduser('~/Downloads')
OUTDIR_BASE = os.path.join(ROOT, 'out/stage3_matrix')

def log(msg):
    line = f"{time.strftime('%H:%M:%S')} {msg}"
    print(line, flush=True)
    with open(LOG, 'a') as f:
        f.write(line + '\n')

def sh(args, timeout=30):
    r = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
    return (r.stdout + r.stderr).strip()

def js(code, timeout=20):
    return sh(['osascript', RUNJS, code], timeout)

def osa(script):
    return sh(['osascript', '-e', script])

def ensure_runjs():
    content = f'''on runJS(jsCode)
    tell application "Safari"
        repeat with w in windows
            repeat with t in tabs of w
                if URL of t contains "{PROJECT_SUBSTR}" then
                    return do JavaScript jsCode in t
                end if
            end repeat
        end repeat
    end tell
    return "ERR_NOTFOUND"
end runJS
on run argv
    return runJS(item 1 of argv)
end run
'''
    with open(RUNJS, 'w') as f:
        f.write(content)

def split_prompts():
    src = os.path.join(ROOT, 'image generator/stage_3_complete_prompts_16_mbti_full_body_outward_accessories.txt')
    out = '/tmp/flow_prompts_stage3'
    os.makedirs(out, exist_ok=True)
    text = open(src).read()
    n = 0
    for m in re.finditer(r'=== STAGE 3: ([A-Z]{4}) ===\n(.*?)(?=\n=== STAGE 3:|\Z)', text, re.S):
        typ, body = m.group(1), m.group(2).strip()
        assert body.startswith('Based on the provided second-stage image, keep'), typ
        rest = body[len('Based on the provided second-stage image'):].lstrip(', ')
        open(f'{out}/{typ}_prefix.txt', 'w').write('Based on the provided second-stage image ')
        open(f'{out}/{typ}_suffix.txt', 'w').write(', ' + rest)
        n += 1
    assert n == 16, n

def wait_done(timeout_s=240):
    """Return 'DONE' | 'LIMIT' | 'FAILED' | 'TIMEOUT'.

    Only inspects the first two tiles (the just-submitted x2 pair, inserted
    at top). Whole-body checks false-positive on stale Failed/limit cards
    left in the gallery DOM from earlier stops.
    """
    start = time.time()
    while time.time() - start < timeout_s:
        time.sleep(5)
        top = js('(function(){var t=document.querySelectorAll("flow-image-tile"); var s=""; for(var i=0;i<Math.min(2,t.length);i++){s+=t[i].innerText+" "} return s})()')
        if 'usage limit' in top:
            return 'LIMIT'
        if 'Failed' in top or 'Sorry' in top:
            return 'FAILED'
        if 'Queued' in top or re.search(r'\d+%', top):
            continue
        # tiles settled: require tile0 to be a generated image tile
        info = js('(function(){var t=document.querySelectorAll("flow-image-tile")[0]; if(!t) return "NOTILE"; var bs=Array.from(t.querySelectorAll("button")).map(function(b){return b.getAttribute("aria-label")||""}); return bs.join("|")})()')
        if 'Reuse prompt' in info:
            return 'DONE'
    return 'TIMEOUT'

def download_first_tile(target_path):
    js('(function(){var v=document.querySelector(".cdk-virtual-scrollable"); if(v) v.scrollTop=0; return "top"})()')
    time.sleep(1.2)
    info = js('(function(){var t=document.querySelectorAll("flow-image-tile")[0]; if(!t) return "NOTILE"; var bs=Array.from(t.querySelectorAll("button")).map(function(b){return b.getAttribute("aria-label")||""}); return bs.join("|")})()')
    if 'Reuse prompt' not in info or 'Download' not in info:
        return f'BAD_TILE0: {info[:200]}'
    before = set(glob.glob(os.path.join(DOWNLOADS, '*.jpg')))
    js('(function(){var t=document.querySelectorAll("flow-image-tile")[0]; var b=Array.from(t.querySelectorAll("button")).find(function(x){return x.getAttribute("aria-label")==="Download"}); if(b) b.click(); return "clicked"})()')
    start = time.time()
    last_size = -1
    while time.time() - start < 40:
        time.sleep(2)
        now = set(glob.glob(os.path.join(DOWNLOADS, '*.jpg')))
        new = now - before
        if new:
            p = sorted(new, key=lambda x: os.path.getmtime(x))[-1]
            sz = os.path.getsize(p)
            if sz == last_size and sz > 10000:
                os.makedirs(os.path.dirname(target_path), exist_ok=True)
                shutil.move(p, target_path)
                return f'OK {sz}'
            last_size = sz
    return 'DOWNLOAD_TIMEOUT'

def run_combo(s3, input_file, output_name):
    target = os.path.join(OUTDIR_BASE, s3, output_name)
    # scroll top + focus + prefix
    js('(function(){var v=document.querySelector(".cdk-virtual-scrollable"); if(v) v.scrollTop=0; return "top"})()')
    time.sleep(0.6)
    js('document.querySelector("[role=textbox]").focus()')
    osa('tell application "Safari" to activate')
    osa('tell application "System Events" to keystroke "a" using command down')
    osa(f'set the clipboard to (read POSIX file "/tmp/flow_prompts_stage3/{s3}_prefix.txt" as «class utf8»)')
    osa('tell application "System Events" to keystroke "v" using command down')
    time.sleep(0.5)
    osa('tell application "System Events" to keystroke "@"')
    time.sleep(1.2)
    js(f'(function(){{var el=document.querySelector("input[placeholder=\\"Search assets\\"]"); if(!el) return "NOSEARCH"; var s=Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype,"value").set; s.call(el,"{input_file}"); el.dispatchEvent(new Event("input",{{bubbles:true}})); return "set"}})()')
    time.sleep(1.2)
    # Exact-line match: generated assets' captions contain the input filename
    # (e.g. "Analyzing image MBTI_ESTJxISTJ.jpg") and must not be picked when
    # regenerating a combo; upload options have the bare filename on its own line.
    match_js = f'function(x){{return x.innerText.split("\\n").map(function(s){{return s.trim()}}).indexOf("{input_file}")>=0}}'
    opt = js(f'(function(){{var b=Array.from(document.querySelectorAll("button[role=option]")).find({match_js}); return b?b.innerText:"NOOPT"}})()')
    if opt == 'NOOPT':
        return 'NOOPT'
    if 'Uploading' in opt:
        return 'UPLOADING:' + opt[:80]
    js(f'(function(){{var b=Array.from(document.querySelectorAll("button[role=option]")).find({match_js}); if(!b) return "NOOPT"; b.click(); return "clicked"}})()')
    time.sleep(1.2)
    chip = js('(function(){var c=document.querySelector(".mention-chip"); return c?c.innerText:"NOCHIP"})()')
    if chip == 'NOCHIP':
        # Some picker states only select on option click; confirm via Add to prompt.
        js('(function(){var b=Array.from(document.querySelectorAll("button")).find(function(x){return x.innerText.trim()==="Add to prompt"}); if(b) b.click(); return b?"addclicked":"noadd"})()')
        time.sleep(1.2)
        chip = js('(function(){var c=document.querySelector(".mention-chip"); return c?c.innerText:"NOCHIP"})()')
    if chip != input_file:
        return f'BADCHIP:{chip}'
    osa('tell application "System Events" to key code 51')
    osa(f'set the clipboard to (read POSIX file "/tmp/flow_prompts_stage3/{s3}_suffix.txt" as «class utf8»)')
    osa('tell application "System Events" to keystroke "v" using command down')
    time.sleep(0.8)
    check = js('(function(){var b=document.querySelector(".generate-icon-button"); return JSON.stringify({disabled:b.disabled, len:document.querySelector("[role=textbox]").innerText.length})})()')
    if '"disabled":true' in check or 'NOCHIP' in check:
        return 'GEN_DISABLED:' + check
    focused = js('(function(){var b=document.querySelector(".generate-icon-button"); b.focus(); return document.activeElement===b})()')
    if focused != 'true':
        return 'NO_FOCUS'
    osa('tell application "Safari" to activate')
    osa('tell application "System Events" to key code 36')
    time.sleep(3)
    st = wait_done()
    if st != 'DONE':
        return st
    return download_first_tile(target)

def main():
    limit = None
    if '--limit' in sys.argv:
        limit = int(sys.argv[sys.argv.index('--limit') + 1])
    ensure_runjs()
    split_prompts()
    if js('document.title') in ('', 'ERR_NOTFOUND'):
        log('ERROR project tab not found'); return
    combos = [l.strip().split('\t') for l in open('/tmp/stage3_combos.tsv') if l.strip()]
    done = skipped = 0
    for s3, inp, outname in combos:
        target = os.path.join(OUTDIR_BASE, s3, outname)
        if os.path.exists(target) and os.path.getsize(target) > 10000:
            skipped += 1
            continue
        if limit is not None and done >= limit:
            break
        log(f'START s3={s3} input={inp} -> {outname}')
        res = run_combo(s3, inp, outname)
        log(f'RESULT s3={s3} input={inp} -> {res}')
        if res.startswith('OK'):
            done += 1
            time.sleep(15)  # pacing: avoid unusual-activity flag
        elif res == 'LIMIT':
            log('STOP usage limit'); break
        elif res in ('FAILED', 'TIMEOUT'):
            # one retry
            log(f'RETRY once s3={s3} input={inp}')
            time.sleep(60)  # backoff before single retry
            res2 = run_combo(s3, inp, outname)
            log(f'RETRY_RESULT s3={s3} input={inp} -> {res2}')
            if res2.startswith('OK'):
                done += 1
            else:
                log('STOP repeated failure'); break
        else:
            log(f'STOP unexpected: {res}'); break
    log(f'BATCH_END done={done} skipped_existing={skipped}')

if __name__ == '__main__':
    main()
