package cookie.slicer.helper;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Helper 1.6.0: the freeze watch (StallWatch) and the other-optimizer check (Others).
 *  S1-S10  the counting: no freeze while frames run, a freeze is measured and named, not on
 *          the menu / loading / right after entering / when the PC slept, the file and the
 *          pc numbers, no user folder in file names
 *  S11     the real thread with a clock that really stands still (and the off switch)
 *  O1-O6   other optimizers: found from the start line, who stands aside, "keep mine"
 *  R1-R4   with "real" (Java 25 + the game's jar on the class path): the fields the watch
 *          reads exist in this game version, and a Lua function of a mod that hangs on the
 *          game's real Lua thread is named with its file and line
 * Usage: StallTest <out dir> [real]
 */
public final class StallTest {
    static int fails;

    static void check(boolean ok, String what) {
        System.out.println((ok ? "  ok   " : "  FAIL ") + what);
        if (!ok) fails++;
    }

    /** a game whose frames the test moves by hand */
    static final class Fake implements StallWatch.Game {
        volatile int frame;
        volatile boolean inGame = true;
        volatile String next = "SlowMod|client/Slow.lua:3|IsoChunk.loadInMainThread";
        volatile boolean broken;
        int asked;

        @Override public int frame() { return frame; }
        @Override public boolean inGame() { return inGame; }
        @Override public String sample() {
            asked++;
            if (broken) throw new IllegalStateException("torn read");
            return next;
        }
    }

    /** runs frames every 16 ms from t for n frames; returns the new time */
    static long play(StallWatch.Core c, Fake g, long t, int n, List<StallWatch.Stall> out) {
        for (int i = 0; i < n; i++) {
            g.frame++;
            for (int k = 0; k < 16; k += 8) {
                StallWatch.Stall s = c.step(t + k, g.frame, g.inGame, g);
                if (s != null) out.add(s);
            }
            t += 16;
        }
        return t;
    }

    /** the frame counter stands still for ms (looked at every 50 ms, like the thread) */
    static long freeze(StallWatch.Core c, Fake g, long t, long ms, List<StallWatch.Stall> out) {
        for (long k = 50; k < ms; k += 50) {
            StallWatch.Stall s = c.step(t + k, g.frame, g.inGame, g);
            if (s != null) out.add(s);
        }
        return t + ms;
    }

    static void counting() {
        System.out.println("the counting");
        List<StallWatch.Stall> out = new ArrayList<>();
        Fake g = new Fake();
        StallWatch.Core c = new StallWatch.Core();
        long t = play(c, g, 1_000_000, 600, out);
        check(out.isEmpty() && g.asked == 0, "S1 10 s of frames: no freeze, the main thread is never looked at");

        t = freeze(c, g, t, 800, out);
        t = play(c, g, t, 5, out);
        check(out.size() == 1 && Math.abs(out.get(0).ms - 800) <= 50, "S2 a freeze of 800 ms is measured (" + (out.isEmpty() ? "-" : out.get(0).ms + " ms") + ")");
        check(out.size() == 1 && "SlowMod".equals(out.get(0).mod) && out.get(0).lua.startsWith("client/Slow.lua:3")
            && out.get(0).java.contains("loadInMainThread"), "S3 it names the mod, the Lua line and the part of the game");
        check(out.size() == 1 && out.get(0).samples == 2, "S3 looked at twice (at 0.5 s and 0.75 s): " + (out.isEmpty() ? "-" : out.get(0).samples));

        out.clear();
        t = freeze(c, g, t, 400, out);
        t = play(c, g, t, 5, out);
        check(out.isEmpty(), "S4 400 ms without a frame is not a freeze");

        // right after entering the world
        out.clear();
        Fake g2 = new Fake();
        StallWatch.Core c2 = new StallWatch.Core();
        long t2 = play(c2, g2, 5_000_000, 40, out);
        t2 = freeze(c2, g2, t2, 3000, out);
        t2 = play(c2, g2, t2, 200, out);
        check(out.isEmpty() && g2.asked == 0, "S5 the first frames after entering the world do not count");
        t2 = freeze(c2, g2, t2, 900, out);
        play(c2, g2, t2, 3, out);
        check(out.size() == 1, "S5 after " + StallWatch.WARM_FRAMES + " frames it does");

        // menu / loading screen
        out.clear();
        g.inGame = false;
        t = play(c, g, t, 300, out);
        t = freeze(c, g, t, 5000, out);
        t = play(c, g, t, 10, out);
        check(out.isEmpty(), "S6 the menu and loading screens are not counted");
        g.inGame = true;
        t = play(c, g, t, 60, out);
        t = freeze(c, g, t, 2000, out);
        check(out.isEmpty(), "S6 back in the world: frames must run for a while first");
        t = play(c, g, t, 200, out);
        out.clear();
        // starts in the world, ends on the menu (the player left)
        t = freeze(c, g, t, 700, out);
        g.inGame = false;
        t = play(c, g, t, 3, out);
        check(out.isEmpty(), "S6 a stop that ends outside the world (leaving the game) is not counted");
        g.inGame = true;
        t = play(c, g, t, 200, out);

        // the PC slept
        out.clear();
        int before = g.asked;
        t = freeze(c, g, t, 200_000, out);
        t = play(c, g, t, 5, out);
        check(out.isEmpty(), "S7 over " + (StallWatch.MAX_MS / 1000) + " s without a frame is not reported as a freeze");
        check(g.asked - before == StallWatch.MAX_SAMPLES, "S7 at most " + StallWatch.MAX_SAMPLES + " looks per freeze: " + (g.asked - before));
        t = play(c, g, t, 200, out);
        t = freeze(c, g, t, 600, out);
        t = play(c, g, t, 3, out);
        check(out.size() == 1, "S7 and the watch works again afterwards");

        // a torn read
        out.clear();
        g.broken = true;
        t = freeze(c, g, t, 700, out);
        t = play(c, g, t, 3, out);
        g.broken = false;
        check(out.size() == 1 && "-".equals(out.get(0).mod), "S8 a look that fails still gives the freeze (unnamed), nothing is thrown");

        StallWatch.Stall s = StallWatch.summarise(1, 900, Arrays.asList("A|a.lua:1|X.y", "B|b.lua:2|X.y", "B|b.lua:9|Z.z"));
        check("B".equals(s.mod) && "b.lua:2".equals(s.lua), "S9 the mod seen in most looks is named");
        s = StallWatch.summarise(1, 900, Arrays.asList("||Display.update < GameWindow.frameStep", "||Display.update < GameWindow.frameStep"));
        check("-".equals(s.mod) && s.java.startsWith("Display.update"), "S9 no Lua running: the part of the game is named");

        check("client/CookieQol/CQ_Radar.lua".equals(StallWatch.shortFile("C:\\Users\\somebody\\Zomboid\\mods\\CookieQol\\42\\media\\lua\\client\\CookieQol\\CQ_Radar.lua"))
            && "X.lua".equals(StallWatch.shortFile("C:\\Users\\somebody\\Desktop\\X.lua")), "S10 file names start at media/lua (no user folder)");
        check("CookieQol".equals(StallWatch.modOf("P:/SteamLibrary/steamapps/workshop/content/108600/3856619799/mods/CookieQol/42/media/lua/client/A.lua"))
            && "game".equals(StallWatch.modOf("P:/SteamLibrary/steamapps/common/ProjectZomboid/media/lua/client/ISUI/ISPanel.lua"))
            && "".equals(StallWatch.modOf("stdlib.lua")), "S10 the mod is the folder after /mods/, the game's own files are 'game'");
    }

    static void fileAndThread(File out) throws Exception {
        System.out.println("the file, the pc numbers, the thread");
        StallWatch.reset();
        for (int i = 1; i <= StallWatch.KEEP + 5; i++) {
            StallWatch.record(new StallWatch.Stall(1000 + i, i % 2 == 0 ? 600 : 1500, i % 2 == 0 ? "ModA" : "ModB", "x.lua:" + i, "J.m", 2), out);
        }
        List<String> lines = Files.readAllLines(new File(out, StallWatch.FILE).toPath(), StandardCharsets.UTF_8);
        check(lines.size() == StallWatch.KEEP + 1 && lines.get(0).startsWith("#") && lines.get(1).contains("x.lua:" + (StallWatch.KEEP + 5) + "|"),
            "S10 the file keeps the last " + StallWatch.KEEP + ", newest first");
        Map<String, String> m = new LinkedHashMap<>();
        StallWatch.status(m);
        check(String.valueOf(StallWatch.KEEP + 5).equals(m.get("stalls")) && "1500".equals(m.get("stall_worst_ms")) && "ModB".equals(m.get("stall_last_mod"))
            && m.get("stall_top").startsWith("ModB:23:34500,ModA:22:13200"), "S10 pc numbers: " + m.get("stalls") + " freezes, top " + m.get("stall_top"));

        // the real thread: frames from a helper thread, then really standing still for 0.9 s
        StallWatch.reset();
        File dir = new File(out, "thread");
        dir.mkdirs();
        Fake g = new Fake();
        StallWatch.want = true;
        Thread w = new Thread(new StallWatch(dir, g), "stall-test");
        w.setDaemon(true);
        w.start();
        long end = System.currentTimeMillis() + 2600;
        while (System.currentTimeMillis() < end) { g.frame++; Thread.sleep(8); }
        Thread.sleep(900);
        end = System.currentTimeMillis() + 300;
        while (System.currentTimeMillis() < end) { g.frame++; Thread.sleep(8); }
        check(StallWatch.count == 1 && StallWatch.lastMs >= 800 && StallWatch.lastMs <= 1200 && new File(dir, StallWatch.FILE).isFile(),
            "S11 the thread: a real stop of 0.9 s gives one freeze of " + StallWatch.lastMs + " ms and the file");
        StallWatch.want = false;
        Thread.sleep(200);
        end = System.currentTimeMillis() + 300;
        while (System.currentTimeMillis() < end) { g.frame++; Thread.sleep(8); }
        Thread.sleep(900);
        end = System.currentTimeMillis() + 300;
        while (System.currentTimeMillis() < end) { g.frame++; Thread.sleep(8); }
        check(StallWatch.count == 1 && "off".equals(StallWatch.state), "S11 switched off: nothing is looked at or counted");
        w.interrupt();
        File st = new File(out, "state-stall");
        st.mkdirs();
        check(StallWatch.saved(st), "S11 no stall.txt = on");
        Helper h = new Helper(dir, st);
        h.setStall(false);
        check(!StallWatch.saved(st) && !StallWatch.want, "S11 the request stall=0 is remembered for the next start");
        h.setStall(true);
        check(StallWatch.saved(st) && StallWatch.want, "S11 and stall=1 turns it back on");
    }

    static void others(File out) throws Exception {
        System.out.println("other optimizers");
        List<String> args = Arrays.asList("-Xmx6g",
            "-javaagent:C:\\Program Files (x86)\\Steam\\steamapps\\workshop\\content\\108600\\3850632691\\mods\\ChadOptimizer\\payload\\ChadBoot.jar",
            "-Dzomboid.steam=1");
        String tool = "-javaagent:\"C:\\Users\\some body\\AppData\\Local\\CookieSlicer\\CookieSlicerHelper.jar\"=client;cachedir=C:\\Users\\some body\\Zomboid -javaagent:D:\\tools\\PZ4CPU-1.2.jar=x";
        List<String> jars = Others.agentJars(args, tool);
        check(jars.equals(Arrays.asList("ChadBoot.jar", "PZ4CPU-1.2.jar")), "O1 other tools on the start line (ours left out): " + jars);
        check(Others.agentJars(Arrays.asList("-Xmx6g"), null).isEmpty() && Others.agentJars(null, "").isEmpty(), "O1 none = none");
        check("chad,pz4cpu".equals(Others.kindsOf(jars, false)) && "chad".equals(Others.kindsOf(new ArrayList<>(), true))
            && "".equals(Others.kindsOf(Arrays.asList("zombiebuddy.jar", "something.jar"), false)), "O2 known optimizers by name or by their classes; unknown tools change nothing");
        check(Others.asideFor("chad", false).equals(new java.util.LinkedHashSet<>(Arrays.asList("speed", "smooth", "loadbox", "logo", "join")))
            && Others.asideFor("pz4cpu", false).equals(new java.util.LinkedHashSet<>(Arrays.asList("smooth")))
            && Others.asideFor("", false).isEmpty() && Others.asideFor("chad", true).isEmpty(), "O3 who stands aside for whom; 'keep mine' = nobody");

        Others.reset();
        Map<String, String> m = new LinkedHashMap<>();
        Others.status(m);
        check(m.isEmpty(), "O4 nothing else in the game: nothing in the pc file, nothing stands aside");
        Map<String, String> sm = new LinkedHashMap<>();
        sm.put("zombies3d", "150");
        sm.put("chunk_ms", "4");
        SmoothHooks.set(sm);
        SmoothHooks.forceInGame = 1;
        check(SmoothHooks.zombies3d() == 150, "O5 before: zombies in 3D = the player's 150");
        Others.apply("chad");
        check(SmoothHooks.zombies3d() == 510 && LoadHook.aside && Others.aside("speed"), "O5 Chad found: zombies in 3D back to the game's 510, loading box and speed-ups aside");
        m.clear();
        Others.status(m);
        check("chad".equals(m.get("others")) && "speed,smooth,loadbox,logo,join".equals(m.get("aside")) && "0".equals(m.get("others_keep")), "O5 pc file: " + m);
        File st = new File(out, "state-others");
        st.mkdirs();
        check("ok".equals(Others.setKeep(true, st)) && SmoothHooks.zombies3d() == 150 && !LoadHook.aside && !Others.aside("speed"),
            "O6 'keep mine': ours is back at once");
        check("1".equals(Helper.read(new File(st, Others.FILE)).get("keep")), "O6 and remembered in others.txt");
        check("ok".equals(Others.setKeep(false, st)) && SmoothHooks.zombies3d() == 510, "O6 switched back: aside again");
        Others.reset();
        SmoothHooks.forceInGame = -1;
        sm.put("zombies3d", "510");
        SmoothHooks.set(sm);
    }

    // ---------------------------------------------------------------- with the game's real classes

    static void real(File out) throws Exception {
        System.out.println("the game's real classes");
        Class<?> cam = Class.forName("zombie.iso.IsoCamera", false, StallTest.class.getClassLoader());
        Class<?> fs = cam.getField("frameState").getType();
        check(fs.getField("frameCount").getType() == int.class && java.lang.reflect.Modifier.isStatic(cam.getField("frameState").getModifiers()),
            "R1 IsoCamera.frameState.frameCount (the frame counter) exists in this game");
        Class<?> lm = Class.forName("zombie.Lua.LuaManager", false, StallTest.class.getClassLoader());
        check(lm.getField("thread").getType() == se.krka.kahlua.vm.KahluaThread.class, "R1 LuaManager.thread exists");

        se.krka.kahlua.j2se.J2SEPlatform p = new se.krka.kahlua.j2se.J2SEPlatform();
        se.krka.kahlua.vm.KahluaTable env = p.newEnvironment();
        se.krka.kahlua.vm.KahluaThread kt = new se.krka.kahlua.vm.KahluaThread(p, env);
        check("".equals(StallWatch.luaNow(kt)) && "".equals(StallWatch.luaNow(null)), "R2 no Lua running: nothing is named");
        final Object gate = new Object();
        final boolean[] inside = { false };
        env.rawset("nap", (se.krka.kahlua.vm.JavaFunction) (se.krka.kahlua.vm.LuaCallFrame f, int n) -> {
            synchronized (gate) { inside[0] = true; gate.notifyAll(); }
            try { Thread.sleep(1500); } catch (InterruptedException e) { /* done */ }
            return 0;
        });
        String src = "local function inner()\n  local a = 1\n  nap()\nend\nreturn function()\n  inner()\nend\n";
        String path = "C:/Users/somebody/Zomboid/mods/SlowMod/42/media/lua/client/SlowMod/Slow.lua";
        // the origin the game itself gives a mod's file (LuaManager.RunLuaInternal): short name, full path, mod id
        se.krka.kahlua.vm.LuaClosure fn = (se.krka.kahlua.vm.LuaClosure) kt.call(
            se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring(src, path, env, new se.krka.kahlua.vm.ChunkOrigin("Slow.lua", path, "SlowMod")), null, null, null);
        // a file whose mod id the game does not know: the folder after /mods/ names it
        se.krka.kahlua.vm.LuaClosure fn2 = (se.krka.kahlua.vm.LuaClosure) kt.call(
            se.krka.kahlua.luaj.compiler.LuaCompiler.loadstring(src, path, env, new se.krka.kahlua.vm.ChunkOrigin("Slow.lua", path.replace("SlowMod", "OtherMod"), null)), null, null, null);
        Thread lua = new Thread(() -> {
            kt.debugOwnerThread = Thread.currentThread();
            kt.call(fn, null, null, null);
        }, "MainThread");
        lua.start();
        synchronized (gate) { while (!inside[0]) gate.wait(5000); }
        String now = StallWatch.luaNow(kt);
        String java = StallWatch.javaNow(lua.getStackTrace());
        check(now.startsWith("SlowMod|client/SlowMod/Slow.lua:3 < client/SlowMod/Slow.lua:6"), "R3 a mod's Lua hanging on the real Lua thread is named with file and line: " + now);
        check(!now.contains("somebody"), "R3 no user folder in it");
        check(java.startsWith("Thread.sleep"), "R3 and the Java place: " + java);
        check(StallWatch.findThread("MainThread") == lua, "R3 the main thread is found by its name");
        lua.join();
        inside[0] = false;
        Thread luaB = new Thread(() -> kt.call(fn2, null, null, null), "MainThread");
        luaB.start();
        synchronized (gate) { while (!inside[0]) gate.wait(5000); }
        now = StallWatch.luaNow(kt);
        check(now.startsWith("OtherMod|client/OtherMod/Slow.lua:3"), "R3 without a mod id the mod folder names it: " + now);
        luaB.join();

        // the whole path: the thread + real looks, frames standing still while that Lua hangs
        StallWatch.reset();
        StallWatch.want = true;
        File dir = new File(out, "real");
        dir.mkdirs();
        final int[] frame = { 0 };
        StallWatch.Game g = new StallWatch.Game() {
            @Override public int frame() { return frame[0]; }
            @Override public boolean inGame() { return true; }
            @Override public String sample() {
                String l = StallWatch.luaNow(kt);
                String j = StallWatch.javaNow(lua.getStackTrace());
                return l.isEmpty() ? "||" + j : l + "|" + j;
            }
        };
        lua.join();
        Thread w = new Thread(new StallWatch(dir, g), "stall-real");
        w.setDaemon(true);
        w.start();
        long end = System.currentTimeMillis() + 2600;
        while (System.currentTimeMillis() < end) { frame[0]++; Thread.sleep(8); }
        inside[0] = false;
        Thread lua2 = new Thread(() -> kt.call(fn, null, null, null), "MainThread");
        lua2.start();
        lua2.join(); // 1.5 s without a frame
        end = System.currentTimeMillis() + 300;
        while (System.currentTimeMillis() < end) { frame[0]++; Thread.sleep(8); }
        w.interrupt();
        String file = new File(dir, StallWatch.FILE).isFile() ? new String(Files.readAllBytes(new File(dir, StallWatch.FILE).toPath()), StandardCharsets.UTF_8) : "";
        check(StallWatch.count == 1 && "SlowMod".equals(StallWatch.lastMod) && file.contains("|mod=SlowMod|lua=client/SlowMod/Slow.lua:3"),
            "R4 end to end: 1 freeze of " + StallWatch.lastMs + " ms, named SlowMod in the file");
        try {
            int f = new StallWatch.Live().frame();
            check(f >= 0, "R4 the live reader reads the game's frame counter (" + f + ")");
        } catch (Throwable t) {
            System.out.println("  note the live frame counter could not be read outside the game here: " + t);
        }
    }

    public static void main(String[] a) throws Exception {
        File out = new File(a[0]);
        out.mkdirs();
        counting();
        fileAndThread(out);
        others(out);
        if (a.length > 1 && "real".equals(a[1])) real(out);
        System.out.println(fails == 0 ? "ALL OK" : fails + " FAILED");
        if (fails != 0) System.exit(1);
    }
}
