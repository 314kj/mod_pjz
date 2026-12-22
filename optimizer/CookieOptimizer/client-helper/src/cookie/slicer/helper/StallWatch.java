package cookie.slicer.helper;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import se.krka.kahlua.vm.ChunkOrigin;
import se.krka.kahlua.vm.Coroutine;
import se.krka.kahlua.vm.KahluaThread;
import se.krka.kahlua.vm.LuaCallFrame;
import se.krka.kahlua.vm.LuaClosure;
import se.krka.kahlua.vm.Prototype;
import zombie.Lua.LuaManager;
import zombie.iso.IsoCamera;

/**
 * Who froze the game (helper 1.6.0). When the picture stands still for half a second or more
 * while playing, this notes what the game's main thread was doing: which mod's Lua (file and
 * line) and which part of the game. Players and admins then see "the freeze came from X"
 * without anyone having to run a profiler.
 *
 * How: a small thread of our own looks at the game's frame counter 20 times a second (one number
 * read; the game itself is not touched and no game class is changed). Only while the counter
 * stands still for STALL_MS does it look at the main thread (its Java stack and the Lua calls in
 * progress), a few times until the picture moves again. So a game that runs well pays nothing.
 * The Lua calls are read from another thread while they may change: every read is guarded, and
 * a half-read answer only means that sample is dropped.
 *
 * Not counted: the menu and loading screens, the first frames after entering the world, and
 * anything over MAX_MS (the PC slept, the game was left). Nothing here is sent anywhere:
 * Zomboid/Lua/CookieSlicer_stalls.txt (the last KEEP freezes, file names from "media/lua" on,
 * so no user folder is in it) and a few numbers in the pc file.
 * Off: "stall=0" in stall.txt next to the jar, or the request stall=0.
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
public final class StallWatch implements Runnable {
    static final int POLL_MS = 50;
    static final int STALL_MS = 500;
    static final int SAMPLE_MS = 250;
    static final int MAX_SAMPLES = 12;
    static final int WARM_FRAMES = 120;
    static final long MAX_MS = 120_000;
    static final int KEEP = 40;
    static final int LUA_DEPTH = 5;
    static final String FILE = "CookieSlicer_stalls.txt";
    static final String SWITCH_FILE = "stall.txt";

    /** what the watch needs from the game (tests give their own) */
    interface Game {
        int frame();
        boolean inGame();
        /** one look at the main thread: "mod|lua chain|java place" */
        String sample();
    }

    /** one finished freeze */
    static final class Stall {
        final long at, ms;
        final String mod, lua, java;
        final int samples;

        Stall(long at, long ms, String mod, String lua, String java, int samples) {
            this.at = at; this.ms = ms; this.mod = mod; this.lua = lua; this.java = java; this.samples = samples;
        }

        String line() {
            return "t=" + at + "|ms=" + ms + "|mod=" + mod + "|lua=" + lua + "|java=" + java + "|n=" + samples;
        }
    }

    // ---------------------------------------------------------------- the counting (no game needed)

    /** Turns "frame counter at time t" into finished freezes. One thread only. */
    static final class Core {
        private int lastFrame = Integer.MIN_VALUE;
        private long lastMove, lastSample;
        private boolean armed, stalled;
        private int warm;
        private final List<String> samples = new ArrayList<>();

        /** @return a freeze that just ended, or null */
        Stall step(long now, int frame, boolean inGame, Game game) {
            if (frame != lastFrame) {
                Stall done = null;
                if (stalled) {
                    long ms = now - lastMove;
                    if (inGame && ms <= MAX_MS) done = summarise(lastMove, ms, samples);
                }
                stalled = false;
                samples.clear();
                // frames must have been running in the world for a while before a stop counts
                if (inGame) { if (warm < WARM_FRAMES) warm += lastFrame == Integer.MIN_VALUE ? 1 : Math.max(1, Math.min(frame - lastFrame, WARM_FRAMES)); }
                else warm = 0;
                armed = inGame && warm >= WARM_FRAMES;
                lastFrame = frame;
                lastMove = now;
                return done;
            }
            if (!armed) return null;
            long still = now - lastMove;
            if (still < STALL_MS) return null;
            if (still > MAX_MS) { // not a freeze any more (PC asleep, game left): forget it
                stalled = false;
                armed = false;
                warm = 0;
                samples.clear();
                return null;
            }
            if (!stalled) {
                stalled = true;
                take(now, game);
            } else if (samples.size() < MAX_SAMPLES && now - lastSample >= SAMPLE_MS) {
                take(now, game);
            }
            return null;
        }

        private void take(long now, Game game) {
            lastSample = now;
            String s = null;
            try { s = game.sample(); } catch (Throwable ignored) { }
            samples.add(s == null ? "||" : s);
        }
    }

    /** the mod / place seen in most samples (a tie: the earlier one) */
    static Stall summarise(long at, long ms, List<String> samples) {
        Map<String, Integer> byMod = new LinkedHashMap<>();
        Map<String, String> firstOf = new HashMap<>();
        for (String s : samples) {
            String[] p = s.split("\\|", -1);
            String mod = p.length > 0 ? p[0] : "";
            String key = mod.isEmpty() ? "java:" + (p.length > 2 ? p[2] : "") : mod;
            byMod.merge(key, 1, Integer::sum);
            firstOf.putIfAbsent(key, s);
        }
        String best = null;
        int bestN = 0;
        for (Map.Entry<String, Integer> e : byMod.entrySet()) {
            if (e.getValue() > bestN) { best = e.getKey(); bestN = e.getValue(); }
        }
        String[] p = best == null ? new String[0] : firstOf.get(best).split("\\|", -1);
        String mod = p.length > 0 && !p[0].isEmpty() ? p[0] : "-";
        String lua = p.length > 1 && !p[1].isEmpty() ? p[1] : "-";
        String java = p.length > 2 && !p[2].isEmpty() ? p[2] : "-";
        return new Stall(at, ms, clean(mod), clean(lua), clean(java), samples.size());
    }

    static String clean(String s) {
        return s.replace('|', '/').replace('\n', ' ').replace('\r', ' ');
    }

    // ---------------------------------------------------------------- reading the game

    /** "media/lua/client/X.lua" style name without the folders above the mod (no user name in it) */
    static String shortFile(String path) {
        if (path == null) return "?";
        String p = path.replace('\\', '/');
        int i = p.lastIndexOf("/media/lua/");
        if (i >= 0) return p.substring(i + "/media/lua/".length());
        int s = p.lastIndexOf('/');
        return s >= 0 ? p.substring(s + 1) : p;
    }

    /** the mod folder a Lua file is in: ".../mods/NAME/...", the game's own files = "game" */
    static String modOf(String path) {
        if (path == null) return "";
        String p = path.replace('\\', '/');
        int i = p.lastIndexOf("/mods/");
        if (i >= 0) {
            int a = i + "/mods/".length(), b = p.indexOf('/', a);
            if (b > a) return p.substring(a, b);
        }
        return p.contains("/media/lua/") ? "game" : "";
    }

    /**
     * The Lua calls in progress on the game's Lua thread, innermost first:
     * "mod|file:line < file:line". Read without stopping the game, so it may be torn: any
     * surprise gives "" (that sample then only has the Java place).
     */
    static String luaNow(KahluaThread kt) {
        try {
            if (kt == null) return "";
            Coroutine co = kt.currentCoroutine;
            if (co == null) return "";
            LuaCallFrame[] st = co.getCallframeStack();
            int top = co.getCallframeTop();
            if (st == null || top <= 0) return "";
            if (top > st.length) top = st.length;
            StringBuilder sb = new StringBuilder();
            String mod = "";
            int n = 0;
            for (int i = top - 1; i >= 0 && n < LUA_DEPTH; i--) {
                LuaCallFrame f = st[i];
                if (f == null) continue;
                LuaClosure c = f.closure;
                if (c == null) continue;
                Prototype p = c.prototype;
                if (p == null) continue;
                ChunkOrigin o = p.origin;
                String path = o == null ? null : o.filename();
                if (path == null && o != null) path = o.file();
                int[] lines = p.lines;
                int pc = f.pc - 1, line = 0;
                if (lines != null && lines.length > 0) line = lines[Math.max(0, Math.min(pc, lines.length - 1))];
                if (mod.isEmpty()) {
                    String id = o == null ? null : o.modId();
                    String m = id != null && !id.isEmpty() ? id : modOf(path);
                    if (!"game".equals(m)) mod = m; // the innermost mod file; the game's own files do not name it
                }
                if (n > 0) sb.append(" < ");
                sb.append(shortFile(path)).append(':').append(line);
                n++;
            }
            if (n == 0) return "";
            return (mod.isEmpty() ? "game" : mod) + "|" + sb;
        } catch (Throwable t) {
            return "";
        }
    }

    /** the part of the game the thread is in: its first frames in the game's own packages */
    static String javaNow(StackTraceElement[] st) {
        if (st == null || st.length == 0) return "";
        StringBuilder sb = new StringBuilder();
        int n = 0;
        String top = st[0].getClassName();
        if (!top.startsWith("zombie.") && !top.startsWith("se.krka.")) {
            sb.append(simple(st[0]));
            n++;
        }
        for (StackTraceElement e : st) {
            if (n >= 3) break;
            String c = e.getClassName();
            if (!c.startsWith("zombie.")) continue;
            if (n > 0) sb.append(" < ");
            sb.append(simple(e));
            n++;
        }
        return sb.toString();
    }

    private static String simple(StackTraceElement e) {
        String c = e.getClassName();
        int i = c.lastIndexOf('.');
        return (i >= 0 ? c.substring(i + 1) : c) + "." + e.getMethodName();
    }

    /** the running game */
    static final class Live implements Game {
        volatile Thread main;

        @Override public int frame() { return IsoCamera.frameState.frameCount; }

        @Override public boolean inGame() { return SmoothHooks.inGame(); }

        @Override public String sample() {
            Thread t = main;
            String java = t == null ? "" : javaNow(t.getStackTrace());
            String lua = luaNow(LuaManager.thread);
            return lua.isEmpty() ? "||" + java : lua + "|" + java;
        }
    }

    static Thread findThread(String name) {
        ThreadGroup g = Thread.currentThread().getThreadGroup();
        while (g.getParent() != null) g = g.getParent();
        Thread[] all = new Thread[Math.max(64, g.activeCount() * 2)];
        int n = g.enumerate(all, true);
        for (int i = 0; i < n; i++) if (all[i] != null && name.equals(all[i].getName())) return all[i];
        return null;
    }

    // ---------------------------------------------------------------- the thread

    static volatile boolean want = true;
    static volatile String state = "off";
    static volatile int count;
    static volatile long worstMs, lastMs, lastAt, totalMs;
    static volatile String lastMod = "", topMods = "";
    private static final List<Stall> recent = new ArrayList<>();
    private static final Map<String, long[]> perMod = new HashMap<>();
    private static volatile boolean started;

    private final File luaDir;
    private final Game game;
    private final Core core = new Core();

    StallWatch(File luaDir, Game game) {
        this.luaDir = luaDir;
        this.game = game;
    }

    static synchronized void start(File luaDir, File stateDir) {
        if (started) return;
        want = saved(stateDir);
        started = true;
        Thread t = new Thread(new StallWatch(luaDir, new Live()), "CookieSlicer-Stall");
        t.setDaemon(true);
        t.start();
    }

    static boolean saved(File stateDir) {
        if (stateDir == null) return true;
        File f = new File(stateDir, SWITCH_FILE);
        return !f.isFile() || !"0".equals(Helper.read(f).get("stall"));
    }

    @Override
    public void run() {
        state = "on";
        long lastLook = 0;
        while (true) {
            try { Thread.sleep(POLL_MS); } catch (InterruptedException e) { return; }
            if (!want) { state = "off"; continue; }
            try {
                long now = System.currentTimeMillis();
                if (game instanceof Live) {
                    Live live = (Live) game;
                    if (live.main == null || !live.main.isAlive()) {
                        if (now - lastLook < 2000) continue;
                        lastLook = now;
                        live.main = SpeedHooks.main != null ? SpeedHooks.main : findThread(SpeedHooks.mainName);
                        if (live.main == null) { state = "wait"; continue; }
                    }
                }
                state = "on";
                Stall s = core.step(now, game.frame(), game.inGame(), game);
                if (s != null) record(s, luaDir);
            } catch (Throwable t) {
                // the game changed under us (a field or class is gone): stop looking, the game runs as usual
                state = "failed: " + t.getClass().getSimpleName();
                System.out.println("[CookieSlicerHelper] freeze watch off (the game runs as usual): " + t);
                return;
            }
        }
    }

    static synchronized void record(Stall s, File luaDir) {
        count++;
        lastMs = s.ms;
        lastAt = s.at;
        lastMod = s.mod;
        totalMs += s.ms;
        if (s.ms > worstMs) worstMs = s.ms;
        long[] m = perMod.computeIfAbsent("-".equals(s.mod) ? "java:" + s.java : s.mod, k -> new long[2]);
        m[0]++;
        m[1] += s.ms;
        topMods = top(perMod, 3);
        recent.add(0, s);
        while (recent.size() > KEEP) recent.remove(recent.size() - 1);
        if (count <= 30) System.out.println("[CookieSlicerHelper] freeze " + s.ms + " ms: " + s.mod + " " + s.lua + " (" + s.java + ")");
        if (luaDir == null) return;
        StringBuilder sb = new StringBuilder("# Cookie Slicer: the game stood still for 0.5 s or more (newest first). ms = how long, mod / lua = the mod's Lua that was running, java = the part of the game\n");
        for (Stall r : recent) sb.append(r.line()).append('\n');
        try {
            Files.write(new File(luaDir, FILE).toPath(), sb.toString().getBytes(StandardCharsets.UTF_8));
        } catch (IOException ignored) {
            // the numbers in the pc file still say it
        }
    }

    /** "name:count:ms,name:count:ms" by total time, longest first */
    static String top(Map<String, long[]> perMod, int n) {
        List<Map.Entry<String, long[]>> l = new ArrayList<>(perMod.entrySet());
        l.sort((a, b) -> Long.compare(b.getValue()[1], a.getValue()[1]));
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < l.size() && i < n; i++) {
            if (i > 0) sb.append(',');
            sb.append(l.get(i).getKey().replace(',', ' ').replace(':', ' ')).append(':').append(l.get(i).getValue()[0]).append(':').append(l.get(i).getValue()[1]);
        }
        return sb.toString();
    }

    /** every 2 s from the helper thread */
    static void status(Map<String, String> m) {
        m.put("stall_watch", state);
        m.put("stalls", Integer.toString(count));
        if (count > 0) {
            m.put("stall_worst_ms", Long.toString(worstMs));
            m.put("stall_total_ms", Long.toString(totalMs));
            m.put("stall_last_ms", Long.toString(lastMs));
            m.put("stall_last_t", Long.toString(lastAt));
            m.put("stall_last_mod", lastMod);
            m.put("stall_top", topMods);
        }
    }

    /** tests */
    static synchronized void reset() {
        count = 0;
        worstMs = lastMs = lastAt = totalMs = 0;
        lastMod = topMods = "";
        recent.clear();
        perMod.clear();
    }
}
