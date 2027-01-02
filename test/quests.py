"""Whole quests from Start to done, in a pretend game: the real code opens the quest menu, scrolls, pins, farms, and decides when it's finished.
The words get misread on purpose, the menu is left open, buffs cover the list. Right means: it said done and every task really was.

  python3 test/quests.py [how many] [first seed] [folder with another version of the macro]"""
import os, re, random, shutil, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
read = lambda p: open(p, encoding='utf-8-sig').read().replace('\r\n', '\n')
call = {'Pineapple': 'Patch', 'Pumpkin': 'Patch', 'Pepper': 'Patch', 'Pine Tree': 'Forest'}
FIELDS = ['Sunflower', 'Dandelion', 'Mushroom', 'Blue Flower', 'Clover', 'Strawberry', 'Spider', 'Bamboo', 'Pineapple', 'Stump', 'Cactus', 'Pumpkin', 'Pine Tree', 'Rose', 'Mountain Top', 'Coconut', 'Pepper']
n_ = lambda n: format(int(n), ',')
field = lambda f, n, have=0: (f'Collect {n_(n)} Pollen from the {f} {call.get(f, "Field")}.', 'field', f, n, have)
color = lambda c, n, have=0: (f'Collect {n_(n)} {c} Pollen.', 'color', c, n, have)
token = lambda t, n, have=0: (f'Collect {n_(n)} {t} Tokens.', 'token', '', n, have)
MOB = {'Spider': ('Spider', 'Spider', 'Spiders'), 'Scorpions': ('Rose', 'Scorpion', 'Scorpions'), 'Werewolves': ('Cactus', 'Werewolf', 'Werewolves')}
def mob(m, n, have=0): return (f'Defeat {n} {MOB[m][1] if n == 1 else MOB[m][2]}.', 'mob', MOB[m][0], n, have)
ants = lambda n, have=0: (f'Defeat {n} Giant Ants.', 'ant', '', n, have)
you = lambda s, n, have=0: (s, 'you', '', n, have)
# the ones Noah really had on January 1
REAL = {
 'Star Journey 1': ('Onett', 0, [color('White', 25e6, 25e6), field('Pumpkin', 10e6, 8662461), field('Pineapple', 5e6, 5e6), field('Dandelion', 2.5e6, 1858864), ('Collect 1,000,000 Goo from White Flowers.', 'color', 'White', 1e6, 1e6), token('Haste', 2500, 2500), token('Honey', 100, 100), ants(10), mob('Werewolves', 5, 5)]),
 "Onett's Yard Art on The Lid": ('Onett', 1, [field('Mountain Top', 100e6, 25919521), ('Collect 250 Stacks of Inspire.', 'token', '', 250, 110), you('Catch 250 Lobs.', 250, 250), you('Activate 25 Anomalies.', 25, 3)]),
 "Honey Bee's Honey Hunt": ('Honey Bee', 0, [token('Honey', 3000, 34)]),
 'Polar Bear: Mashed Blooms': ('Polar Bear', 0, [field('Pumpkin', 90000, 90000), ('Catch 100 White Bloom Petals.', 'petal', 'Spider', 100, 9.5), ('Catch 10 Cyan Bloom Petals.', 'petal', 'Stump', 10, 0), mob('Spider', 1, 1)]),
 'Meticulously Crafted': ('Science Bear', 0, [you('Discover 23 Bee Types.', 23, 23), you('Craft 10 Ingredients with the Blender.', 10), field('Pumpkin', 3333333), field('Cactus', 3333333)]),
 "Honey Bee's Honey Wreath?": ('Honey Bee', 1, [token('Honey', 99999, 15841), you('Complete 99,999 Honey Conversion Links.', 99999, 42594)]),
 'Eight To Eight': ('Mother Bear', 0, [you('Feed 100 Sunflower Seeds to your Bees.', 100)]),
 'Brown Bear: Solo-Spide': ('Brown Bear', 0, [field('Spider', 2.7e6, 787818)]),
 'Bee A Star': ('Black Bear', 0, [color('White', 20e6, 20e6), field('Mountain Top', 15e6, 710866), field('Pine Tree', 8e6, 8e6), field('Rose', 8e6, 7913478), field('Stump', 3e6, 3e6), field('Pineapple', 3e6, 3e6), field('Sunflower', 3e6, 3e6)]),
 'Bamboo Boogie 2: Bamboo Boogaloo': ('Black Bear', 0, [field('Bamboo', 30e6, 21762222)]),
 'Rocky Red Mountain': ('Black Bear', 0, [color('Red', 30e6), field('Mountain Top', 20e6), field('Dandelion', 10e6)]),
}
CAN = [k for k in REAL if any(t[1] != 'you' and t[4] < t[3] for t in REAL[k][2])]

def book():
    out = {}
    for name, asks in re.findall(r'"([^"]+)", "((?:[A-Z][\w ]+ \d+\|?)+)"', read(ROOT + '/lib/QuestBook.ahk').split('QUEST_ASKS := Map(')[1]):
        out[name] = ('Black Bear', 0, [field(a.rsplit(' ', 1)[0], float(a.rsplit(' ', 1)[1])) for a in asks.split('|')])
    return out

def case(seed, more):
    r = random.Random(seed); quests = dict(REAL); first = 'Star Journey 1' if seed >= 1000 else CAN[seed % len(CAN)] if seed % 3 else None
    if not first:                       # another Black Bear quest, somewhere on the way
        first = r.choice(list(more)); who, ev, ts = more[first]
        quests[first] = (who, ev, [(t[0], t[1], t[2], t[3], t[3] * r.choice([0, 0, .3, .8, .97, .985, .995, 1]) if t[3] < 6e7 else t[3] * r.uniform(.9, .99)) for t in ts])
        if all(t[4] >= t[3] for t in quests[first][2]): quests[first][2][0] = quests[first][2][0][:4] + (0,)
    want = [first]
    if r.random() < .35: want += r.sample([k for k in CAN if k != first], r.randint(1, 2))
    names = list(quests); r.shuffle(names); names = [n for n in names if n in want or r.random() < .75]
    bad = r.choice([0, .1, .3, .6])
    qs = '@'.join(';'.join([n, quests[n][0], str(quests[n][1]), str(int(r.random() < .3))] + ['~'.join([t[0], t[1], t[2], str(int(t[3])), str(float(t[4]))]) for t in quests[n][2]]) for n in names)
    return f'{seed}#{bad}#{"|".join(want)}#{qs}#{int(r.random() < .3)}'

def run(cases, root, tag):
    d = tempfile.mkdtemp(prefix='quest' + tag); shutil.copytree(root + '/lib', d + '/lib'); stub = read(HERE + '/quests.txt')
    s = read(root + '/FunnyBeeMacro.ahk').replace('#Include lib\\OCR.ahk\n', '')
    i = s.index('if A_Args.Length && A_Args[1] = "/start"'); g = re.search(r'^global SimShots := .*$', stub, re.M)[0]
    s = g + '\n' + s[:i] + '\nSetTimer SelfUpdate, 0\nSetTimer CheckReader, 0\nSetTimer QuestTest, -300\nCritical "Off"\n' + s[s.index('return\n', i):]
    stub = stub.replace(g, ''); src = {'main': s}; names = set(re.findall(r'^([A-Z]\w*)\([^\n]*\) (?:=>|\{)', stub, re.M))
    for f in os.listdir(d + '/lib'):
        if f.endswith('.ahk'): src[f] = read(d + '/lib/' + f)
    for n in names:
        for k in src: src[k] = re.sub(r'^' + n + r'\([^\n]*?\) *(?:=>[^\n]*\n(?:[ \t]+[^\n]*\n)*|\{[^\n]*\n(?:[^\n]*\n)*?\}\n)', '', src[k], count=1, flags=re.M)
    for k in src:
        if k not in ('Menu.ahk', 'Popup.ahk', 'Gdip_All.ahk', 'Sight.ahk', 'Update.ahk'): src[k] = src[k].replace('A_TickCount', 'SimTick()')
    src['QuestTab.ahk'] = src['QuestTab.ahk'].replace('A_Now', 'SimNow()')
    for k in ('QuestTab.ahk', 'QuestMenu.ahk', 'Quest.ahk', 'QuestRead.ahk'): src[k] = re.sub(r'\bSleep[ (]([^\n,)]+)\)?', r'Pass(\1)', src[k])
    src['Quest.ahk'] += '\nglobal OCR := {}\n'
    for k, t in src.items(): open(d + ('/FunnyBeeMacro.ahk' if k == 'main' else '/lib/' + k), 'w', encoding='utf-8-sig').write(t + ('\n' + stub if k == 'main' else ''))
    open(d + '/cases.txt', 'w', encoding='utf-8').write('\n'.join(cases)); shutil.copy(HERE + '/back.png', d + '/back.png')
    exe = os.environ.get('AHK') or next(p for p in [ROOT + '/AutoHotkey64.exe', r'C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe', '/tmp/exe/AutoHotkey64.exe'] if os.path.exists(p))
    os.environ.get('KEEP') and open(d + '/live.txt', 'w').close(); shutil.copy(exe, d + '/ahk.exe'); os.makedirs(d + '/logs', exist_ok=True); long = str(90 + 240 * len(cases))
    if os.name == 'nt': subprocess.run([d + '/ahk.exe', '/ErrorStdOut=UTF-8', 'FunnyBeeMacro.ahk'], cwd=d, timeout=int(long))
    else:
        env = {k: os.environ[k] for k in ['PATH', 'WINEPREFIX'] if k in os.environ} | {'HOME': os.path.expanduser('~'), 'USER': 'bee', 'LANG': 'C.UTF-8', 'WINEDEBUG': '-all'}
        subprocess.run(['timeout', long, 'xvfb-run', '-a', '-s', '-screen 0 1920x1080x24', 'sh', '-c', 'wine ahk.exe /ErrorStdOut=UTF-8 FunnyBeeMacro.ahk > err.txt 2>&1'], cwd=d, env=env, stderr=subprocess.DEVNULL)
    get = lambda f: read(d + '/' + f) if os.path.exists(d + '/' + f) else ''
    out = get('result.txt'), get('fails.txt'), get('err.txt')
    if not os.environ.get('KEEP'): shutil.rmtree(d, True)
    else: print('kept', d)
    return out

def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 30; first = int(sys.argv[2]) if len(sys.argv) > 2 else 1; root = sys.argv[3] if len(sys.argv) > 3 else ROOT
    res, fails, err = run([case(s, book()) for s in range(first, first + n)], root, str(first))
    print(res.strip() or 'nothing ran: ' + err[-1500:])
    if fails: open('/tmp/quest-fails-%d.txt' % first, 'w').write(fails)
    return 'over: %d of %d right' % (n, n) in res
if __name__ == '__main__': sys.exit(0 if main() else 1)
