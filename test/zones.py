"""Farms every zone in a pretend Bee Swarm, with everything that ever went wrong thrown in: a solid object in the
way, the camera getting turned, being pushed, and an update in the middle of it. All zones have to pass, or publish.sh refuses.

  python3 test/zones.py                 all zones (about 20 minutes)
  python3 test/zones.py "Blue Flower"   only this one (doesn't count for publishing)

Linux: needs wine, xvfb and openbox. Windows: works on AutoHotkey itself, but takes over the mouse and keys meanwhile."""
import hashlib, os, re, shutil, subprocess, sys, tempfile, time
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
WIN = os.name == 'nt'
SWAP = ['PromptBlue', 'PollenPct', 'BoostLine', 'UpdateBoosts', 'RedMessage', 'FieldFromMessages', 'WrongField', 'Snapshot', 'FieldNow']
START = 'if A_Args.Length && A_Args[1] = "/start"\n    SetTimer(() => StartMacro(), -500)\nStartUpdates()\nStartSight()\n'

def read(p):
    return open(p, encoding='utf-8-sig').read().replace('\r\n', '\n')

def code_hash():
    """Everything that can change how it plays. Version number and news don't count."""
    h = hashlib.sha256()
    for f in ['FunnyBeeMacro.ahk'] + sorted('lib/' + n for n in os.listdir(ROOT + '/lib')):
        t = open(ROOT + '/' + f, 'rb').read().replace(b'\r\n', b'\n')
        t = b'\n'.join(l for l in t.split(b'\n') if not re.match(rb'global (VERSION|NEWS) :=', l))
        h.update(f.encode() + b'\0' + t)
    return h.hexdigest()

def fields():
    m = read(ROOT + '/lib/Map.ahk'); m = m[m.index('PLACES := Map('):]
    m = m[:m.index('\n)\n')]
    return {n: (float(l), float(w)) for n, l, w in re.findall(r'"([A-Z][\w ]+)", \{bees: \d+, long: ([\d.]+), wide: ([\d.]+)', m)}

def build(d):
    shutil.copytree(ROOT + '/lib', d + '/lib')
    s = read(ROOT + '/FunnyBeeMacro.ahk').replace('#Include lib\\OCR.ahk\n', '')
    assert START in s, 'the start of FunnyBeeMacro.ahk changed, update START in zones.py'
    s = s.replace(START, 'SetTimer CheckReader, 0\nSetTimer SelfUpdate, 0\nSetTimer UpdateHud, 0\nStartSight()\nSetTimer Sim, -500\n')
    for n in SWAP:
        m = re.search(r'^' + n + r'\([^\n]*?\) *(=>[^\n]*\n|\{[^\n]*\n(?:[^\n]*\n)*?\}\n)', s, re.M)
        assert m, n + ' is gone, update SWAP in zones.py'
        s = s[:m.start()] + s[m.end():]
    open(d + '/FunnyBeeMacro.ahk', 'w', encoding='utf-8-sig').write(s + '\n' + read(HERE + '/sim.txt'))
    open(d + '/lib/Quest.ahk', 'a', encoding='utf-8').write('\nglobal OCR := {}\n')
    shutil.copy(HERE + '/game.ahk', d + '/game.ahk'); shutil.copy(HERE + '/eyes.ahk', d + '/lib/Eyes.ahk')
    os.makedirs(d + '/eyes', exist_ok=True); os.makedirs(d + '/logs', exist_ok=True)
    for f, n in re.findall(r'\{file: "([^"]+)", size: (\d+)', read(ROOT + '/lib/Sight.ahk')):
        open(d + '/eyes/' + f, 'wb').truncate(int(n))     # empty stand-ins, so it doesn't download the real AI

def case(i, name, size):
    """A different mix for every zone, always the same one for the same zone."""
    long, wide = size
    side = 1 if i % 2 else -1
    rock = (round(side * wide * 0.3, 1), round((1 if i % 3 else -1) * long * 0.3, 1), [1.2, 1.8, 2.4][i % 3])
    return {'SOLID': '%s,%s,%s' % rock, 'YAWAT': '17000,%s' % [30, 90, -45, 180, -20, -90][i % 6], 'SHOVE': '5' if i % 2 else '', 'LIVE': '1' if i % 3 == 0 else '', 'rock': rock}

CALM = ['Mountain Top', 'Blue Flower', 'Sunflower']      # and these once more with no trouble at all: nothing may get slower

def play(name, c, exe, keep=None):
    d = tempfile.mkdtemp(prefix='bee'); build(d)
    env = dict(os.environ, ZONE=name, **{k: v for k, v in c.items() if k != 'rock'})
    try:
        if WIN:
            g = subprocess.Popen([exe, '/ErrorStdOut=UTF-8', 'game.ahk', name, '1.2', '0', '0'], cwd=d, env=env); time.sleep(3)
            m = subprocess.Popen([exe, '/ErrorStdOut=UTF-8', 'FunnyBeeMacro.ahk', name], cwd=d, env=env)
            for _ in range(100):
                time.sleep(1)
                if os.path.exists(d + '/r.txt') and 'tokens=' in read(d + '/r.txt'): break
            else: m.kill()
            g.kill()
        else:
            shutil.copy(exe, d + '/ahk.exe')          # wine crashes on some variables, so only the few it needs
            keepers = ['PATH', 'WINEPREFIX', 'SOLID', 'YAWAT', 'SHOVE', 'LIVE', 'ZONE']
            env = {k: env[k] for k in keepers if k in env} | {'HOME': os.path.expanduser('~'), 'USER': 'bee', 'LANG': 'C.UTF-8', 'WINEDEBUG': '-all'}
            open(d + '/run.sh', 'w').write('openbox 2>/dev/null &\nwineserver -k 2>/dev/null; sleep 1\n'
                'wine ahk.exe /ErrorStdOut=UTF-8 game.ahk "$1" 1.2 0 0 > gerr.txt 2>&1 &\nsleep 5\n'
                'wine ahk.exe /ErrorStdOut=UTF-8 FunnyBeeMacro.ahk "$1" > err.txt 2>&1 &\n'
                'for i in $(seq 100); do sleep 1; grep -q tokens= r.txt 2>/dev/null && break; done; sleep 1; wineserver -k; true\n')
            subprocess.run(['timeout', '130', 'xvfb-run', '-a', '-s', '-screen 0 1920x1009x24', 'bash', 'run.sh', name], cwd=d, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        text = read(d + '/r.txt') if os.path.exists(d + '/r.txt') else ''
        logs = ''.join(read(d + '/logs/' + f) for f in os.listdir(d + '/logs'))
        for f in ['err.txt', 'gameerr.txt']:
            if os.path.exists(d + '/' + f):
                text += ''.join('\nerror: ' + l for l in open(d + '/' + f, encoding='utf-8', errors='replace').read().splitlines() if re.search(r'line \d+|==>', l))[:300]
        return text, logs
    finally:
        if keep: shutil.rmtree(keep, True); shutil.copytree(d, keep)
        shutil.rmtree(d, True)

def judge(text, rock, logs=''):
    bad = []; m = re.search(r'tokens=(\d+) missed=(\d+) outside=(\d+) late=([\d.]+) max=([\d.]+) yaw=(-?\d+) bumps=(\d+) fps=(\d+) still=([\d.]+) live=(\d) walls=(\S*)', text)
    if not m: return ['no result: ' + text.strip()[-200:]], None
    got, missed, out, yaw = int(m[1]), int(m[2]), int(m[3]), int(m[6]) % 360
    if 'ended:' in text or 'returned early' in text: bad.append('stopped farming: ' + re.search(r'(ended:.*|returned early)', text)[1])
    if 'error:' in text: bad.append(re.search(r'error:.*', text)[0])
    # normal is about 85 %. Finding its way back after the camera got turned costs up to 15 of the 42 seconds
    calm = rock is None
    checks = len(re.findall('Checking the direction|Straightening', logs))
    if calm and checks > 1: bad.append('checked the camera %d times for nothing' % checks)
    if calm and got < (got + missed) * 0.75: bad.append('a quiet field, but only %d of %d tokens' % (got, got + missed))
    if got < 25 or got < (got + missed) * 0.5: bad.append('tokens: %d of %d' % (got, got + missed))
    if 'updating' in text and m[10] != '1': bad.append('the update never went in')
    if float(m[9]) > 8: bad.append('stood still for %s seconds' % m[9])
    if out > 3: bad.append('left the zone for %d frames' % out)
    if min(yaw, 360 - yaw) > 4: bad.append('camera ended %d degrees off' % yaw)
    if float(m[4]) > 2: bad.append('lost its place: %s flowers off at the end' % m[4])
    for w in filter(None, m[11].split(';')):
        x, y = map(float, w.split(','))
        if calm: bad.append('saw a wall in an empty field at ' + w); continue
        if ((x - rock[0]) ** 2 + (y - rock[1]) ** 2) ** 0.5 > rock[2] + 4: bad.append('saw a wall that is not there at ' + w)
    return bad, m[0]

def main():
    if sys.argv[1:] == ['--hash']: return print(code_hash())
    exe = os.environ.get('AHK') or next((p for p in [ROOT + '/AutoHotkey64.exe', r'C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe', '/tmp/exe/AutoHotkey64.exe'] if os.path.exists(p)), None)
    if not exe: sys.exit('Set AHK to AutoHotkey64.exe (v2)')
    before, every, want = code_hash(), fields(), sys.argv[1:]
    mix = int(os.environ.get('MIX', '0'))        # another number gives every zone other trouble
    done = HERE + '/passed.txt'; fails = 0; rows = []
    runs = [(n, n, case(i + mix, n, s)) for i, (n, s) in enumerate(every.items())]
    runs += [('quiet ' + n, n, {'SOLID': '', 'YAWAT': '', 'SHOVE': '0.01', 'LIVE': '', 'rock': None}) for n in CALM]
    for title, name, c in runs:
        if want and title not in want: continue
        for _ in range(2):                       # once more only if the pretend game never got going, never for a bad result
            text, logs = play(name, c, exe, os.environ.get('KEEP'))
            if text or 'Landed' in logs: break
        bad, line = judge(text, c['rock'], logs); fails += bool(bad)
        rows.append('%-19s %s  %s' % (title, 'FAIL ' + '; '.join(bad) if bad else 'pass', line or '')); print(rows[-1], flush=True)
    print('%d of %d runs pass' % (len(rows) - fails, len(rows)))
    if fails: sys.exit(1)
    if not want and not mix and code_hash() == before:
        open(done, 'w', newline='\n').write(before + '\n' + '\n'.join(rows) + '\n')
if __name__ == "__main__": main()
