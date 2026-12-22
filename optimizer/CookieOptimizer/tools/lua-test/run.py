#!/usr/bin/env python3
"""Lua tests of the Cookie Slicer mod without the game (needs: pip install lupa).
   python3 -I run.py            runs every test_*.lua twice (English and Thai texts)
Also checks: every Lua file of the mod compiles as Lua 5.1, the UI_CookieSlicer_* keys the Lua
uses exist in both languages, both languages have the same keys, every sandbox option has its
texts. Copyright (c) AKA / Cookie Cheetah. All rights reserved."""
import glob, json, os, re, sys
from lupa import lua51

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'CookieSlicer', 'Contents', 'mods', 'CookieSlicer', '42', 'media'))
LUA = os.path.join(MOD, 'lua')
fails = 0

def check(ok, what):
    global fails
    print(('  ok   ' if ok else '  FAIL ') + what)
    if not ok:
        fails += 1

def texts(lang, name):
    with open(os.path.join(LUA, 'shared', 'Translate', lang, name), encoding='utf-8') as f:
        return json.load(f)

def run(test, lang):
    global fails
    rt = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = rt.globals()
    g.MOD_LUA = LUA
    g.TEST_DIR = HERE
    t = rt.eval('{}')
    for k, v in texts(lang, 'UI.json').items():
        t[k] = v
    g.TEXTS = t
    rt.execute(open(os.path.join(HERE, 'prelude.lua'), encoding='utf-8').read())
    try:
        rt.execute('dofile(...)', os.path.join(HERE, test))
    except Exception as e:  # a test that stops half-way is a failure
        print('  FAIL %s stopped: %s' % (test, e))
        fails += 1
    fails += int(g.T_FAILS)
    return int(g.T_OKS)

print('static checks')
rt = lua51.LuaRuntime()
bad = []
files = sorted(glob.glob(os.path.join(LUA, '**', '*.lua'), recursive=True))
for f in files:
    src = open(f, encoding='utf-8').read()
    r = rt.eval('function(s, n) local f, e = loadstring(s, n) return e end')(src, os.path.basename(f))
    if r:
        bad.append(str(r))
check(not bad, 'L1 all %d Lua files of the mod compile as Lua 5.1%s' % (len(files), (': ' + '; '.join(bad)) if bad else ''))
en, th = texts('EN', 'UI.json'), texts('TH', 'UI.json')
check(set(en) == set(th), 'L2 English and Thai have the same %d UI keys%s' % (len(en), '' if set(en) == set(th) else ': ' + ', '.join(sorted(set(en) ^ set(th)))))
used = set()
for f in files:
    src = open(f, encoding='utf-8').read()
    used |= set(re.findall(r'"(UI_CookieSlicer_[A-Za-z0-9_]+)"', src))
    if 'local function T(key' in src:  # T("Key") = UI_CookieSlicer_Key
        for k in re.findall(r'\bT\(\s*"([A-Za-z0-9_]+)"', src):
            used.add('UI_CookieSlicer_' + k)
missing = sorted(k for k in used if k not in en and not k.endswith('_'))
check(not missing, 'L3 every UI text the Lua names exists (%d keys)%s' % (len(used), '' if not missing else ': ' + ', '.join(missing)))
sen, sth = texts('EN', 'Sandbox.json'), texts('TH', 'Sandbox.json')
opts = re.findall(r'option CookieSlicer\.(\w+)', open(os.path.join(MOD, 'sandbox-options.txt'), encoding='utf-8').read())
miss = [o for o in opts for d in (sen, sth) for k in ('Sandbox_CookieSlicer_' + o, 'Sandbox_CookieSlicer_' + o + '_tooltip') if k not in d]
check(not miss and set(sen) == set(sth), 'L4 every sandbox option (%s) has its name and tooltip in both languages' % ', '.join(opts))
luasrc = ''.join(open(f, encoding='utf-8').read() for f in files)
check(all(('CookieSlicer.' + o in luasrc) or (o in luasrc) for o in opts), 'L5 every sandbox option is read by the Lua')
for k in en:
    a, b = set(re.findall(r'%\d', en[k])), set(re.findall(r'%\d', th[k]))
    if a != b:
        check(False, 'L6 %s: placeholders differ (EN %s, TH %s)' % (k, sorted(a), sorted(b)))
check(True, 'L6 placeholders (%1 ...) compared in both languages')
import subprocess
check(subprocess.call([sys.executable, '-I', os.path.join(HERE, '..', 'make_texts.py'), '--check']) == 0,
      'L7 CookieSlicer_Texts.lua is up to date with EN/UI.json (else run tools/make_texts.py)')

oks = 0
for lang in ('EN', 'TH'):
    print('== texts: ' + lang)
    for test in sorted(glob.glob(os.path.join(HERE, 'test_*.lua'))):
        oks += run(os.path.basename(test), lang)
print('ALL OK (%d checks)' % oks if fails == 0 else '%d FAILED' % fails)

# The same tests on the game's own Lua (Kahlua). Needs PZ_JAR (an unsigned copy of the game's
# projectzomboid.jar), PZ_COMPILE_JAR (see client-helper/build.sh), JAVA25 and PZ_STDLIB_DIR
# (a folder holding the game's stdlib.lua).
jar, cjar, java, std = (os.environ.get(k) for k in ('PZ_JAR', 'PZ_COMPILE_JAR', 'JAVA25', 'PZ_STDLIB_DIR'))
if jar and cjar and java and std:
    import subprocess, tempfile
    tmp = tempfile.mkdtemp()
    subprocess.check_call(['javac', '--release', '21', '-nowarn', '-cp', cjar, '-d', tmp, os.path.join(HERE, 'KahluaRun.java')])
    r = subprocess.call([java, '-cp', tmp + os.pathsep + jar, 'KahluaRun', '--compile'] + files, cwd=std)
    fails += 1 if r else 0
    def lua_str(v):
        return '"' + v.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n').replace('\r', '') + '"'
    for lang in ('EN', 'TH'):
        print('== the game\'s Lua, texts: ' + lang)
        tf = os.path.join(tmp, 'texts_%s.lua' % lang)
        with open(tf, 'w', encoding='utf-8') as f:
            f.write('TEXTS = {}\n')
            for k, v in texts(lang, 'UI.json').items():
                f.write('TEXTS[%s] = %s\n' % (lua_str(k), lua_str(v)))
        tests = sorted(glob.glob(os.path.join(HERE, 'test_*.lua')))
        r = subprocess.call([java, '-cp', tmp + os.pathsep + jar, 'KahluaRun', LUA, tf, os.path.join(HERE, 'prelude.lua')] + tests, cwd=std)
        fails += 1 if r else 0
else:
    print('(the game\'s own Lua: skipped, set PZ_JAR, PZ_COMPILE_JAR, JAVA25 and PZ_STDLIB_DIR to run it)')
sys.exit(1 if fails else 0)
