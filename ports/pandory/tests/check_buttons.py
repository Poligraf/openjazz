#!/usr/bin/env python3
"""Drive the host test build with cabinet scancodes through the real menus and check what the game did.
usage: check_buttons.py <OpenJazz test binary> <folder with Jazz Jackrabbit data>"""
import os, re, shutil, subprocess, sys, tempfile

BIN, DATA = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]) + '/'
A, B, C, D, E, F = 4, 5, 6, 7, 8, 9
I, P2SEL = 12, 38
START, P2START = 30, 31
RIGHT, LEFT, DOWN, UP = 79, 80, 81, 82
# control bit positions in the STATE line (io/controls.h)
C_UP, C_DOWN, C_LEFT, C_RIGHT, C_JUMP, C_SWIM, C_FIRE, C_CHANGE, C_ENTER, C_ESCAPE = range(10)
C_PAUSE = 16

fails = 0

def check(name, ok):
    global fails
    print(('ok   ' if ok else 'FAIL ') + name)
    if not ok:
        fails += 1

def press(at, code, hold=4, level=True):
    p = 'L' if level else ''
    return '%s%d:%d:d;%s%d:%d:u' % (p, at, code, p, at + hold, code)

# real menus: Start skips the intro, A picks New game / episode / difficulty, Start skips the planet
INTO_LEVEL = ';'.join([press(40, START, 3, False), press(100, A, 3, False), press(140, A, 3, False),
                       press(180, A, 3, False), press(215, START, 3, False)])

def run(keys, end=None, into=True, seed={}):
    work = tempfile.mkdtemp()
    for name, data in seed.items():
        with open(os.path.join(work, name), 'wb') as f:
            f.write(data)
    env = dict(os.environ, HOME=work, SDL_VIDEODRIVER='offscreen', SDL_RENDER_DRIVER='software',
               SDL_AUDIODRIVER='dummy', OPENJAZZ_TEST_WINDOW='640x480',
               OPENJAZZ_TEST_KEYS=(INTO_LEVEL + ';' if into else '') + keys)
    if end is not None:
        env['OPENJAZZ_TEST_END'] = str(end)
    r = subprocess.run([BIN, DATA], cwd=work, env=env, capture_output=True, text=True, timeout=150)
    states = []
    for line in r.stdout.splitlines():
        m = re.match(r'STATE (\d+) L(-?\d+) screen=(\S+)(.*) ctl=([01]+)$', line)
        if m:
            s = dict(re.findall(r'(\w+)=(-?\d+)', m.group(4)))
            s = {k: int(v) for k, v in s.items()}
            s.update(frame=int(m.group(1)), L=int(m.group(2)), screen=m.group(3), ctl=m.group(5))
            states.append(s)
    files = {}
    for name in os.listdir(work):
        with open(os.path.join(work, name), 'rb') as f:
            files[name] = f.read()
    shutil.rmtree(work)
    return r.returncode, states, files

def lv(states, a, b):
    return [s for s in states if a <= s['L'] <= b and s['screen'] == 'level']

def on(states, a, b, bit):
    return any(s['ctl'][bit] == '1' for s in lv(states, a, b))

# --- movement and action buttons in a level ---
code, st, _ = run(';'.join([
    press(60, RIGHT, 40), press(130, LEFT, 40), press(200, A, 20), press(280, B, 20),
    press(330, C, 4), press(370, UP, 10), press(400, DOWN, 10),
    press(430, D), press(450, E), press(470, F)]), end=500)
check('the level starts from the real menus with Start and A', bool(lv(st, 30, 60)))
x = lambda t: lv(st, t, t)[0]['x']
y = lambda t: lv(st, t, t)[0]['y']
check('right arrow walks right', on(st, 61, 99, C_RIGHT) and x(100) > x(59))
check('left arrow walks left', on(st, 131, 169, C_LEFT) and x(170) < x(129))
check('A jumps (up in the air, controls jump+swim)', on(st, 201, 219, C_JUMP) and on(st, 201, 219, C_SWIM)
      and min(s['y'] for s in lv(st, 201, 260)) < y(199))
check('B fires', on(st, 281, 299, C_FIRE) and not on(st, 281, 299, C_JUMP))
check('C changes weapon', on(st, 330, 336, C_CHANGE) and not on(st, 330, 336, C_FIRE))
check('up and down arrows arrive', on(st, 371, 385, C_UP) and on(st, 401, 415, C_DOWN))
for name, at in (('D', 430), ('E', 450), ('F', 470)):
    seen = lv(st, at + 1, at + 12)
    check(name + ' alone does nothing', bool(seen) and all(set(s['ctl']) == {'0'} and not s['menu']
          and not s['paused'] for s in seen))
check('the run ended by the test, not by the game', code == 3)

# --- Select pauses, Start opens and closes the game menu, both players ---
for start, sel, who in ((START, I, 'player 1'), (P2START, P2SEL, 'player 2')):
    code, st, _ = run(';'.join([press(60, sel), press(110, sel), press(160, start), press(220, start)]), end=260)
    check(who + ' Select pauses', any(s['paused'] for s in lv(st, 62, 105)))
    check(who + ' Select resumes', lv(st, 140, 140)[0]['paused'] == 0)
    check(who + ' Start opens the menu', lv(st, 190, 190)[0]['menu'] == 1)
    check(who + ' Start closes the menu', lv(st, 250, 250)[0]['menu'] == 0)

# --- quit paths ---
for start, who in ((START, 'player 1'), (P2START, 'player 2')):
    code, st, files = run(';'.join(['L60:%d:d' % start, press(70, D), 'L90:%d:u' % start]), end=400)
    check(who + ' hold Start + D quits with code 0', code == 0 and st[-1]['L'] < 80)
    check('settings are saved on quit', 'openjazz.cfg' in files)

# game menu: down x4 = "quit game" -> episode menu; Start backs out to the main menu, Start selects Exit, A confirms
keys = [press(60, START)] + [press(90 + 30 * i, DOWN) for i in range(4)] + [press(230, A)]
keys += [press(300, START), press(340, START), press(380, A), press(440, START)]
code, st, _ = run(';'.join(keys), end=700)
check('game menu "quit game" leaves the level', any(s['screen'] == 'GameMenu::newGameEpisode' and s['L'] > 230 for s in st))
check('main menu: Start then A shows the closing screen', any(s['screen'] == 'JJ1Scene::play' and 381 < s['L'] <= 445 for s in st))
check('Start skips it and the game exits with code 0', code == 0 and st[-1]['L'] < 500)

# game menu "save": A opens the slot list, A writes the slot; main menu "load game" starts from it
keys = [press(60, START), press(90, DOWN), press(120, A), press(170, A)]
code, st, files = run(';'.join(keys), end=300)
check('game menu "save" opens the slot list with A', any(s['screen'] == 'FileMenu::main' for s in st))
check('A picks a slot and the level menu returns', any(s['screen'] == 'level' for s in st if s['L'] > 180))
check('saving writes SAVE.0 in the game folder', len(files.get('SAVE.0', b'')) > 100)

# the written file is what "load game" reads: the slot starts a level again
saved = files.get('SAVE.0', b'')
keys = [press(40, START, 3, False), press(100, DOWN, 3, False), press(140, A, 3, False),
        press(180, A, 3, False), press(225, START, 3, False)]
code, st, _ = run(';'.join(keys), end=320, into=False, seed={'SAVE.0': saved})
check('main menu "load game" starts the saved level', any(s['screen'] == 'level' for s in st))

# Start goes back in a sub menu
keys = [press(60, START), press(90, DOWN), press(120, DOWN), press(150, DOWN), press(180, A),
        press(230, A), press(280, START), press(330, START)]
code, st, _ = run(';'.join(keys), end=380)
names = [s['screen'] for s in st]
check('setup from the game menu opens with A', 'Menu::generic' in names)
check('Start backs out of setup to the level', lv(st, 370, 370) != [])

print('%d failure(s)' % fails)
sys.exit(1 if fails else 0)
