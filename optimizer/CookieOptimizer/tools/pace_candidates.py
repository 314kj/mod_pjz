#!/usr/bin/env python3
"""Cookie Pace candidates: find mod handlers that run every frame / for every zombie.

Reads only. Two inputs, use either or both:
  --mods <dir>      a Workshop content folder (...\\workshop\\content\\108600) or one mod folder;
                    finds Events.OnTick.Add / Events.OnZombieUpdate.Add of named functions
  --report <file>   a CookieProfile_client_report.txt written by the Cookie Profiler;
                    keeps the OnTick / OnZombieUpdate rows with their share of the main thread
  --modlist <file>  optional: only mods whose id / workshop id is in this text file

Output: a ranked list for a HUMAN to read. Nothing here goes on the Pace list by itself.
A handler may be added to LIST in 02_CookiePace.lua only after reading it: it must not move
a zombie, change speed / target / animation, send packets, change a value the game syncs,
count frames or add up time per call.

  python3 -I pace_candidates.py --mods <dir> [--modlist modlist.txt] [--report r.txt]
"""
import argparse
import os
import re
import sys

EVENTS = ("OnTick", "OnZombieUpdate")
ADD = re.compile(r"Events\s*\.\s*(OnTick|OnZombieUpdate)\s*\.\s*Add\s*\(\s*([A-Za-z_][\w\.:]*)\s*\)")
INLINE = re.compile(r"Events\s*\.\s*(OnTick|OnZombieUpdate)\s*\.\s*Add\s*\(\s*function")
# rough hints that a handler is heavy; only a sort key, never a verdict
HINTS = [
    (re.compile(r"getZombieList|getCell\s*\(\s*\)\s*:\s*getObjectList|getOnlinePlayers"), 3, "scans a list"),
    (re.compile(r"\bfor\s+[\w,\s]+\s*=\s*[^,\n]+,[^\n]+do|\bfor\s+[\w,\s]+\s+in\s+(i?pairs)"), 1, "loop"),
    (re.compile(r"getSquare|getGridSquare|getFreeTile|getChunk"), 2, "reads map squares"),
    (re.compile(r"getInventory\s*\(|getItems\s*\(|getAllEval|getAllType"), 2, "reads inventory"),
    (re.compile(r"sendClientCommand|sendServerCommand|transmit"), -100, "SENDS DATA: do not pace"),
    (re.compile(r"setX\s*\(|setY\s*\(|setTarget|setPath|pathTo|setSpeed|setWalkType|setVariable|changeState|setTurnAlert"), -100, "MOVES / CHANGES ZOMBIE: do not pace"),
    (re.compile(r"\b(\w*(?:tick|frame|counter|count)\w*)\s*=\s*\1\s*\+\s*1", re.I), -100, "COUNTS FRAMES: do not pace"),
    (re.compile(r"getTimestamp|getGameTime\s*\(\s*\)\s*:\s*getWorldAgeHours|os\.time"), -50, "uses time: check"),
]


def read(path):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def find_def(text, name):
    """Return (line, body) of the function called name (last path part), or (None, '')."""
    short = re.escape(name.split(".")[-1].split(":")[-1])
    pats = [
        r"^\s*(?:local\s+)?function\s+[\w\.:]*%s\s*\(" % short,
        r"^\s*(?:local\s+)?[\w\.]*%s\s*=\s*function\s*\(" % short,
    ]
    lines = text.splitlines()
    for i, ln in enumerate(lines):
        if any(re.search(p, ln) for p in pats):
            body = "\n".join(lines[i:i + 120])
            return i + 1, body
    return None, ""


def score(body):
    s, notes = 0, []
    for rx, w, label in HINTS:
        if rx.search(body):
            s += w
            notes.append(label)
    return s, notes


def wanted_ids(path):
    if not path:
        return None
    ids = set()
    for ln in read(path).splitlines():
        for tok in re.split(r"[;,\s]+", ln):
            tok = tok.strip().strip("\\/")
            if tok:
                ids.add(tok.lower())
    return ids


def scan_mods(root, ids):
    out = []
    for dp, dn, fn in os.walk(root):
        parts = dp.replace("\\", "/").split("/")
        for f in fn:
            if not f.lower().endswith(".lua"):
                continue
            p = os.path.join(dp, f)
            rel = p[len(root):].replace("\\", "/").lstrip("/")
            seg = rel.split("/")
            wid = seg[0] if seg else ""
            mod = ""
            if "mods" in seg:
                i = seg.index("mods")
                if i + 1 < len(seg):
                    mod = seg[i + 1]
            if ids is not None and wid.lower() not in ids and mod.lower() not in ids:
                continue
            text = read(p)
            if "Events" not in text:
                continue
            for m in ADD.finditer(text):
                line, body = find_def(text, m.group(2))
                s, notes = score(body)
                out.append(dict(ev=m.group(1), mod=mod, wid=wid, file=rel, fn=m.group(2),
                                line=line, score=s, notes=notes))
            n_inline = len(INLINE.findall(text))
            if n_inline:
                out.append(dict(ev="(inline)", mod=mod, wid=wid, file=rel, fn="%d anonymous" % n_inline,
                                line=None, score=-1, notes=["anonymous function: Pace cannot list it"]))
    return out


ROW = re.compile(r"^\s*([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+(\S+)\s+(\S.*?)\s+(client|server|shared)\s+(\S.*):(\d+)\s*$")


def scan_report(path):
    out = []
    sec = False
    for ln in read(path).splitlines():
        if ln.startswith("== Top functions"):
            sec = True
            continue
        if ln.startswith("== ") and sec:
            break
        if not sec:
            continue
        m = ROW.match(ln)
        if m and m.group(5) in EVENTS:
            out.append(dict(core=float(m.group(1)), move=float(m.group(2)), cps=float(m.group(3)),
                            mx=float(m.group(4)), ev=m.group(5), mod=m.group(6).strip(),
                            file=m.group(8), line=int(m.group(9))))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mods")
    ap.add_argument("--report")
    ap.add_argument("--modlist")
    a = ap.parse_args()
    if not a.mods and not a.report:
        ap.error("give --mods and/or --report")
    if a.report:
        rows = scan_report(a.report)
        print("== From the profiler report (share of the main thread, biggest first) ==")
        for r in sorted(rows, key=lambda r: -r["core"]):
            print("%6.2f%% core  %7.1f calls/s  max %4.0f ms  %-15s %-28s %s:%d" % (
                r["core"], r["cps"], r["mx"], r["ev"], r["mod"], r["file"], r["line"]))
        print()
    if a.mods:
        res = scan_mods(a.mods, wanted_ids(a.modlist))
        res.sort(key=lambda r: (-r["score"], r["mod"], r["file"]))
        print("== Handlers added with Events.OnTick / OnZombieUpdate (read before listing) ==")
        print("score = rough heaviness hint, below 0 = do not pace. file:line is what Pace matches on.")
        for r in res:
            print("%4d  %-14s %-26s %-14s %s:%s  %s  [%s]" % (
                r["score"], r["ev"], r["mod"] or "?", r["wid"], r["file"], r["line"] or "?", r["fn"],
                ", ".join(r["notes"])))
        print("\n%d handler(s) found." % len(res))


if __name__ == "__main__":
    sys.exit(main())
