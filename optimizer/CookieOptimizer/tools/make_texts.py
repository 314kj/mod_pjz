#!/usr/bin/env python3
"""Writes client/CookieSlicer_Texts.lua from Translate/EN/UI.json.

The window can show English while the game is in Thai (its TH | EN switch). The game only
loads the texts of its own language, so the English ones are also kept in a Lua table.
Run this after every change to EN/UI.json (the Lua tests fail when the two differ):

    python3 -I make_texts.py            writes the file
    python3 -I make_texts.py --check    exit 1 when the file is out of date
"""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(HERE, '..', '..', 'CookieSlicer', 'Contents', 'mods', 'CookieSlicer', '42', 'media', 'lua')
SRC = os.path.join(LUA, 'shared', 'Translate', 'EN', 'UI.json')
OUT = os.path.join(LUA, 'client', 'CookieSlicer_Texts.lua')
PREFIX = 'UI_CookieSlicer_'


def lua_string(s):
    out = []
    for ch in s:
        if ch == '\\':
            out.append('\\\\')
        elif ch == '"':
            out.append('\\"')
        elif ch == '\n':
            out.append('\\n')
        elif ch == '\r':
            continue
        else:
            out.append(ch)
    return '"' + ''.join(out) + '"'


def build():
    with open(SRC, encoding='utf-8') as f:
        texts = json.load(f)
    lines = [
        '-- Cookie Slicer (client): the English texts, for the TH | EN switch of the window.',
        '-- MADE BY tools/make_texts.py FROM Translate/EN/UI.json. Do not edit by hand.',
        '',
        'if isServer() then return end',
        'local CS = CookieSlicer',
        'if not CS then return end',
        '',
        'CS.TEXTS_EN = {',
    ]
    for key in sorted(texts):
        if key.startswith(PREFIX):
            lines.append('    [%s] = %s,' % (lua_string(key[len(PREFIX):]), lua_string(texts[key])))
    lines += ['}', '']
    return '\n'.join(lines)


if __name__ == '__main__':
    want = build()
    if '--check' in sys.argv:
        have = open(OUT, encoding='utf-8').read() if os.path.exists(OUT) else ''
        sys.exit(0 if have == want else 1)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(want)
    print('wrote', os.path.normpath(OUT))
