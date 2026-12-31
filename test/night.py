"""Throws everything that can stop the macro at it, one after the other, like in the middle of the night. It has to go on every time.
The list of messages comes out of the code itself, so a new way to stop gets tested by itself.

  python3 test/night.py"""
import os, re, shutil, subprocess, sys, tempfile, time
sys.argv = [sys.argv[0], '--hash']; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import zones
from zones import read, ROOT
# These may stop it, because going on would be wrong: you pressed Stop, your own time limit, or something only you may decide
MAY_STOP = r'^stopped$|Time limit|cost items|needs you|I can.t see the quest'

def messages():
    out = []
    for f in ['FunnyBeeMacro.ahk'] + sorted('lib/' + n for n in os.listdir(ROOT + '/lib') if n.endswith('.ahk')):
        for m in re.finditer(r'throw (?:[^\n]*? : )?StopRun\((.*)\)', read(ROOT + '/' + f)):
            t = ''.join(re.findall(r'"((?:[^"`]|`.)*)"', m[1])).strip()
            if t and not re.search(MAY_STOP, t) and t not in out: out.append(t)
    return out

def main():
    exe = os.environ.get('AHK') or next(p for p in [ROOT + '/AutoHotkey64.exe', r'C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe', '/tmp/exe/AutoHotkey64.exe'] if os.path.exists(p))
    d = tempfile.mkdtemp(prefix='bee'); shutil.copytree(ROOT + '/lib', d + '/lib')
    s = read(ROOT + '/FunnyBeeMacro.ahk').replace('#Include lib\\OCR.ahk\n', ''); stub = read(HERE + '/night.txt')
    i = s.index('if A_Args.Length && A_Args[1] = "/start"'); s = s[:i] + 'global Night1, Bag1\nSetTimer SelfUpdate, 0\nSetTimer CheckReader, 0\nSetTimer NightTest, -500\nCritical "Off"\n' + re.search(r'^global Night1 := .*$', stub, re.M)[0] + '\n' + s[s.index('return\n', i):]
    stub = re.sub(r'^global Night1 := .*$', '', stub, flags=re.M)
    src = {'main': s}; names = re.findall(r'^([A-Z]\w*)\([^\n]*\) (?:=>|\{)', stub, re.M)
    for f in os.listdir(d + '/lib'):
        if f.endswith('.ahk'): src[f] = read(d + '/lib/' + f)
    for n in names:                     # take the real one out, the pretend one takes its place
        for k in src:
            src[k] = re.sub(r'^' + n + r'\([^\n]*?\) *(?:=>[^\n]*\n|\{[^\n]*\n(?:[^\n]*\n)*?\}\n)', '', src[k], count=1, flags=re.M)
    src['Rejoin.ahk'] = src['Rejoin.ahk'].replace('Sleep(2500)', 'Sleep(20)'); src['main'] = src['main'].replace('Sleep 2000\n', 'Sleep 20\n')
    src['Quest.ahk'] += '\nglobal OCR := {}\n'
    for k, t in src.items():
        open(d + ('/FunnyBeeMacro.ahk' if k == 'main' else '/lib/' + k), 'w', encoding='utf-8-sig').write(t + ('\n' + stub if k == 'main' else ''))
    msgs = messages(); steps = ['OK', 'OK']
    for m in msgs: steps += [m, 'OK']
    steps += ['ERROR', 'UNSET', 'ZERO', 'TIMER', 'MISS', 'MISS', 'MISS', 'MISS', 'MISS'] + msgs[:12]      # and many in a row, without a good trip in between
    open(d + '/messages.txt', 'w', encoding='utf-8').write('\n'.join(steps)); shutil.copy(exe, d + '/ahk.exe'); os.makedirs(d + '/logs', exist_ok=True)
    if os.name == 'nt': subprocess.run([d + '/ahk.exe', '/ErrorStdOut=UTF-8', 'FunnyBeeMacro.ahk'], cwd=d, timeout=200)
    else:
        env = {k: os.environ[k] for k in ['PATH', 'WINEPREFIX'] if k in os.environ} | {'HOME': os.path.expanduser('~'), 'USER': 'bee', 'LANG': 'C.UTF-8', 'WINEDEBUG': '-all'}
        subprocess.run(['timeout', '200', 'xvfb-run', '-a', '-s', '-screen 0 1920x1080x24', 'sh', '-c', 'wine ahk.exe /ErrorStdOut=UTF-8 FunnyBeeMacro.ahk > err.txt 2>&1; wineserver -k'], cwd=d, env=env, stderr=subprocess.DEVNULL)
    res = read(d + '/night-result.txt') if os.path.exists(d + '/night-result.txt') else ''
    logs = ''.join(read(d + '/logs/' + f) for f in os.listdir(d + '/logs') if f.endswith('.txt'))
    if os.environ.get('KEEP'): shutil.rmtree(os.environ['KEEP'], True); shutil.copytree(d, os.environ['KEEP'])
    shutil.rmtree(d, True)
    ok = 'night over' in res and 'BAD' not in res
    print('%d ways to stop, %d steps: %s' % (len(msgs), len(steps), 'it always went on' if ok else 'FAIL')); print(res.strip().split('\n')[-1])
    return ok
if __name__ == '__main__': sys.exit(0 if main() else 1)
