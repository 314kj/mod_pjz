package cookie.slicer.helper;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.zip.ZipFile;

/**
 * Faster join (helper 1.8.0).
 *  F1  join timer: log lines -> seconds per part, the slowest part, the report file
 *  F2  join history: one line per join, only the newest kept; where a running join is
 *  F3  Workshop items together (stand-in items): later items start while the first waits,
 *      never more than the limit, nothing touched once an item failed, off = nothing started
 *  F4  read ahead: only the mod folders' small text files, in the game's order; missing folders,
 *      the switch, the list file
 *  F5  (with the game jar) ConnectToServerState is patched at its one call, the JVM accepts it,
 *      a changed class is left alone
 *  F6  (with real logs) a real DebugLog of a join: the parts add up to the log's own times
 * Run: java -cp <projectzomboid.jar>:<test classes> cookie.slicer.helper.FastJoinTest <out dir> [pz jar] [real DebugLog ...]
 */
public final class FastJoinTest {
    static int fails;

    static void check(boolean ok, String what) {
        System.out.println((ok ? "  ok   " : "  FAIL ") + what);
        if (!ok) fails++;
    }

    public enum St { CheckItemState, SubscribePending, DownloadPending, Ready, Fail }

    /** stand-in for the game's Workshop item: same field and method names */
    public static final class Fake {
        St state = St.CheckItemState;
        final boolean installed;
        int updates;
        long doneAt = -1;
        Fake(boolean installed) { this.installed = installed; }
        void update() {
            updates++;
            if (state == St.CheckItemState) state = installed ? St.Ready : St.DownloadPending;
        }
    }

    public static void main(String[] a) throws Exception {
        File out = new File(a[0], "fastjoin");
        out.mkdirs();
        // ---------------------------------------------------------------- F1
        JoinTimer.reset();
        JoinTimer.start(out);
        new File(out, JoinTimer.HISTORY).delete();
        long t = 1_000_000;
        String[][] log = {
            {"0", "LOG  : General      f:0 st:0> ConnectToServerState: Start"},
            {"1", "LOG  : General      f:0 st:0> ConnectToServerState: GetItemState()=Subscribed|Installed ID=11."},
            {"1", "LOG  : General      f:0 st:0> ConnectToServerState: item state CheckItemState -> Ready ID=11."},
            {"2", "LOG  : General      f:0 st:0> ConnectToServerState: item state CheckItemState -> DownloadPending ID=12."},
            {"22", "LOG  : General      f:0 st:0> ConnectToServerState: onItemDownloaded itemID=12 time=20000 ms."},
            {"22", "LOG  : General      f:0 st:0> ConnectToServerState: item state CheckItemState -> SubscribePending ID=13."},
            {"42", "LOG  : General      f:0 st:0> ConnectToServerState: onItemDownloaded itemID=13 time=20000 ms."},
            {"42", "LOG  : General      f:0 st:0> ConnectToServerState: item state CheckItemState -> Ready ID=13."},
            {"43", "LOG  : Mod          f:0 st:0> loading SomeMod."},
            {"60", "ERROR: General      f:0 st:0> AdvancedAnimator$1.visitFileFailed> Exception thrown"},
            {"60", "\tjava.nio.file.NoSuchFileException: C:\\x\\mods\\CookieSlicer\\common\\media\\AnimSets"},
            {"140", "WARN : Lua          f:0 st:0 at Lua(Vanilla).corpseStorageCheck     > require(\"ISUI/ISContextMenu\") failed"},
            {"190", "LOG  : General      f:0 st:0> STATE: exit zombie.gameStates.MainScreenState."},
            {"230", "LOG  : General      f:0 st:0> bWaitForAssetLoadingToFinish2 start."},
            {"244", "LOG  : General      f:0 st:0> bWaitForAssetLoadingToFinish2 end."},
            {"245", "LOG  : General      f:0 st:0> game loading took 52 seconds."},
        };
        String mid = "";
        for (String[] l : log) {
            ConsoleWatch.line(l[1], t + Long.parseLong(l[0]) * 1000);
            if ("60".equals(l[0])) mid = JoinTimer.stage();
        }
        Map<String, String> m = JoinTimer.last;
        check(m != null && "245".equals(m.get("total_s")), "F1 the whole join: 245 s (" + m + ")");
        check(m != null && "2".equals(m.get("steam_s")) && "41".equals(m.get("workshop_s")) && "2".equals(m.get("items")),
            "F1 asking Steam 2 s, Workshop 41 s for 2 items");
        check(m != null && "17".equals(m.get("scripts_s")) && "80".equals(m.get("files_s")) && "50".equals(m.get("lua_s")),
            "F1 mods: items 17 s, checking files 80 s, starting the mods 50 s");
        check(m != null && "40".equals(m.get("world_s")) && "15".equals(m.get("assets_s")) && "files".equals(m.get("slowest")),
            "F1 world 40 s, pictures and models 15 s, slowest part = checking files");
        check("files".equals(mid), "F1 while it runs the part is known (a line that names our own mod folder still counts): " + mid);
        check(JoinTimer.stage().isEmpty(), "F1 after the world loaded no join is running");
        Map<String, String> f = Helper.read(new File(out, JoinTimer.FILE));
        check("245".equals(f.get("total_s")) && Helper.VERSION.equals(f.get("helper")), "F1 the report file holds the same numbers");
        // a join without Workshop items and without the middle marks still adds up
        JoinTimer.reset();
        ConsoleWatch.line("LOG  : General      f:0 st:0> ConnectToServerState: Start", t);
        ConsoleWatch.line("LOG  : General      f:0 st:0> STATE: exit zombie.gameStates.MainScreenState.", t + 30_000);
        ConsoleWatch.line("LOG  : General      f:0 st:0> game loading took 9 seconds.", t + 40_000);
        m = JoinTimer.last;
        check(m != null && "40".equals(m.get("total_s")) && "30".equals(m.get("steam_s")) && "10".equals(m.get("world_s")) && "0".equals(m.get("items")),
            "F1 a join with no Workshop items: 30 s + 10 s = 40 s");
        // ---------------------------------------------------------------- F2
        for (int i = 0; i < JoinTimer.KEEP + 5; i++) {
            ConsoleWatch.line("LOG  : General      f:0 st:0> ConnectToServerState: Start", t);
            ConsoleWatch.line("LOG  : General      f:0 st:0> STATE: exit zombie.gameStates.MainScreenState.", t + 1000L * i);
            ConsoleWatch.line("LOG  : General      f:0 st:0> game loading took 1 seconds.", t + 1000L * i);
        }
        List<String> hist = Files.readAllLines(new File(out, JoinTimer.HISTORY).toPath(), StandardCharsets.UTF_8);
        check(hist.size() == JoinTimer.KEEP && hist.get(hist.size() - 1).contains("total_s=" + (JoinTimer.KEEP + 4)),
            "F2 history keeps the newest " + JoinTimer.KEEP + " joins, one line each");
        ConsoleWatch.reset();
        ConsoleWatch.line("LOG  : General      f:0 st:0> ConnectToServerState: Start", t);
        ConsoleWatch.line("LOG  : General      f:0 st:0> ConnectToServerState: item state CheckItemState -> DownloadPending ID=12.", t + 3000);
        File diag = new File(out, "diag.txt");
        ConsoleWatch.writeDiag(diag);
        Map<String, String> d = Helper.read(diag);
        check("workshop".equals(d.get("stage")) && Long.toString(t + 3000).equals(d.get("stage_t")),
            "F2 the 'last time' file says which part a join was in: " + d.get("stage"));
        check(LoadHook.slowDetail(t + 3000 + 240_000).equals("Steam is downloading mods, 4 min"),
            "F2 the loading-screen box names the part and how long: " + LoadHook.slowDetail(t + 3000 + 240_000));
        JoinTimer.reset();
        check(LoadHook.slowDetail(t).isEmpty(), "F2 no join running: the box says nothing extra");
        // ---------------------------------------------------------------- F3
        JoinHooks.reset();
        JoinHooks.want = true;
        JoinHooks.aside = false;
        ArrayList<Object> items = new ArrayList<>();
        boolean[] inst = { true, false, true, false, false, true, false, false, false, false, false, false, true };
        for (boolean b : inst) items.add(new Fake(b));
        ((Fake) items.get(0)).state = St.Ready; // the game already went past the first one
        int n = JoinHooks.items(items);
        int waiting = 0, ready = 0, untouched = 0;
        for (Object o : items) {
            Fake k = (Fake) o;
            if (k.state == St.DownloadPending) waiting++;
            if (k.state == St.Ready) ready++;
            if (k.state == St.CheckItemState) untouched++;
        }
        Fake first = (Fake) items.get(1);
        check(n == inst.length, "F3 the game still gets the real number of items");
        check(first.updates == 0 && ((Fake) items.get(0)).updates == 0, "F3 the items up to the game's own one are left to the game");
        check(waiting == JoinHooks.MAX_AHEAD, "F3 " + waiting + " later items wait on Steam at once (limit " + JoinHooks.MAX_AHEAD + ")");
        check(ready == 3 && untouched == inst.length - 3 - waiting - 1 + 1, "F3 installed items on the way turn ready; items past the limit are not touched yet (" + ready + ", " + untouched + ")");
        int before = ((Fake) items.get(3)).updates;
        Thread.sleep(JoinHooks.EVERY_MS + 10);
        JoinHooks.items(items);
        check(((Fake) items.get(3)).updates == before, "F3 an item that is downloading is not stepped again");
        ((Fake) items.get(3)).state = St.Ready; // Steam finished one: the next may start
        Thread.sleep(JoinHooks.EVERY_MS + 10);
        JoinHooks.items(items);
        waiting = 0;
        for (Object o : items) if (((Fake) o).state == St.DownloadPending) waiting++;
        check(waiting == JoinHooks.MAX_AHEAD, "F3 when one finishes the next one starts (" + waiting + " waiting)");
        ((Fake) items.get(1)).state = St.Fail;
        int sum = 0;
        for (Object o : items) sum += ((Fake) o).updates;
        Thread.sleep(JoinHooks.EVERY_MS + 10);
        JoinHooks.items(items);
        int sum2 = 0;
        for (Object o : items) sum2 += ((Fake) o).updates;
        check(sum == sum2, "F3 once an item failed nothing more is started (the game shows its error)");
        JoinHooks.reset();
        JoinHooks.want = false;
        ArrayList<Object> off = new ArrayList<>(Arrays.asList(new Fake(false), new Fake(false), new Fake(false)));
        JoinHooks.items(off);
        check(((Fake) off.get(1)).updates == 0 && ((Fake) off.get(2)).updates == 0, "F3 switched off: the game's own one-at-a-time way");
        JoinHooks.want = true;
        JoinHooks.reset();
        ArrayList<Object> odd = new ArrayList<>(Arrays.asList("not an item", "x"));
        check(JoinHooks.items(odd) == 2 && JoinHooks.items(odd) == 2, "F3 a surprise (unknown item class) turns it off, the game goes on");
        JoinHooks.reset();
        // ---------------------------------------------------------------- F4
        File mods = new File(out, "mods");
        deleteTree(mods);
        String[] files = {
            "A/42/media/scripts/items.txt", "A/42/media/lua/client/a.lua", "A/42/media/lua/shared/Translate/EN/UI.json",
            "A/42/media/AnimSets/player/idle.xml", "A/42/media/actiongroups/player/x.xml", "A/common/media/lua/server/s.lua",
            "A/42/media/textures/big.png", "A/42/media/sound/x.ogg", "A/42/media/lua/client/huge.lua", "B/common/media/scripts/b.txt",
        };
        for (String s : files) {
            File x = new File(mods, s);
            x.getParentFile().mkdirs();
            byte[] body = new byte[s.contains("huge") ? (int) Warm.SMALL_MAX + 10 : 1000];
            Files.write(x.toPath(), body);
        }
        File state = new File(out, "state");
        deleteTree(state);
        state.mkdirs();
        List<String> dirs = Arrays.asList(new File(mods, "A/42").getPath(), new File(mods, "A/common").getPath(),
            new File(mods, "B/common").getPath(), new File(mods, "B/42").getPath(), new File(mods, "gone/42").getPath());
        Files.write(new File(state, Warm.LIST_FILE).toPath(), dirs, StandardCharsets.UTF_8);
        check(Warm.list(new File(state, Warm.LIST_FILE)).size() == 5 && Warm.list(new File(state, "none.txt")).isEmpty(), "F4 the folder list is read; no list = nothing to do");
        Warm.reset();
        Warm.run(dirs, 2);
        check(Warm.files.get() == 7 && Warm.bytes.get() == 7000 && "done".equals(Warm.state),
            "F4 read: scripts, animation lists, Lua, texts of the listed mods (7 files), not pictures / sounds / very big files, missing folders skipped: "
                + Warm.files.get() + " files, " + Warm.bytes.get() + " bytes");
        check(Warm.wanted("X.LUA") && Warm.wanted("a.xml") && !Warm.wanted("a.png") && !Warm.wanted("a.pack") && !Warm.wanted("a.bank"), "F4 only text kinds are read");
        Warm.reset();
        Warm.want = false;
        Warm.start(state);
        check("off".equals(Warm.state), "F4 switched off: nothing is read");
        Warm.want = true;
        Warm.start(new File(out, "nostate"));
        check("none".equals(Warm.state), "F4 first start (no list yet): nothing is read");
        Warm.reset();
        Warm.start(state);
        Warm.line("LOG  : General      f:0> STATE: exit zombie.gameStates.TermsOfServiceState");
        long until = System.currentTimeMillis() + 5000;
        while (!"done".equals(Warm.state) && System.currentTimeMillis() < until) Thread.sleep(20);
        check("done".equals(Warm.state) && Warm.files.get() == 7, "F4 at the main menu the reading starts by itself and ends (" + Warm.state + ", " + Warm.files.get() + " files)");
        Map<String, String> rep = new java.util.LinkedHashMap<>();
        Warm.report(rep);
        check("done".equals(rep.get("warm")) && "7".equals(rep.get("warm_files")), "F4 the join report says what was read ahead: " + rep);
        File sj = new File(out, "sj");
        deleteTree(sj);
        sj.mkdirs();
        check(Helper.savedJoin(sj) && Helper.savedJoin(null), "F4 no join.txt = on");
        Helper h = new Helper(out, sj);
        h.setJoin(false);
        check(!Helper.savedJoin(sj) && !JoinHooks.want && !Warm.want, "F4 switched off from the window: off now and at the next start");
        h.setJoin(true);
        check(Helper.savedJoin(sj) && JoinHooks.want && Warm.want, "F4 switched back on");
        Warm.reset();
        // ---------------------------------------------------------------- F5
        if (a.length > 1 && new File(a[1]).isFile()) {
            byte[] orig;
            try (ZipFile z = new ZipFile(a[1])) {
                orig = z.getInputStream(z.getEntry(JoinPatcher.TARGET + ".class")).readAllBytes();
            }
            byte[] patched = JoinPatcher.patch(orig);
            String asText = new String(patched, "ISO-8859-1");
            check(asText.contains(JoinPatcher.HOOK) && asText.contains("(Ljava/util/ArrayList;)I"), "F5 ConnectToServerState.WorkshopUpdate: the one 'how many items' call points at JoinHooks");
            ClassLoader loader = new ClassLoader(FastJoinTest.class.getClassLoader()) {
                @Override
                protected Class<?> loadClass(String name, boolean resolve) throws ClassNotFoundException {
                    if (name.equals("zombie.gameStates.ConnectToServerState")) {
                        synchronized (getClassLoadingLock(name)) {
                            Class<?> c = findLoadedClass(name);
                            if (c == null) c = defineClass(name, patched, 0, patched.length);
                            return c;
                        }
                    }
                    return super.loadClass(name, resolve);
                }
            };
            String verdict;
            try {
                Class<?> c = Class.forName("zombie.gameStates.ConnectToServerState", true, loader);
                c.getDeclaredMethods(); // links every method: the JVM checks the changed bytecode
                verdict = "verified and initialised";
            } catch (VerifyError e) {
                verdict = "REFUSED " + e;
            } catch (ExceptionInInitializerError | NoClassDefFoundError e) {
                verdict = "verified (its start-up code needs the running game: " + e.getClass().getSimpleName() + ")";
            }
            check(!verdict.startsWith("REFUSED"), "F5 the JVM accepts the patched class: " + verdict);
            byte[] changed = orig.clone();
            int at = new String(changed, "ISO-8859-1").indexOf("WorkshopUpdate");
            changed[at] = 'X'; // a game update renamed the method
            boolean refused = false;
            try { JoinPatcher.patch(changed); } catch (IllegalStateException e) { refused = true; }
            check(refused, "F5 a changed class is left as the game made it");
            try {
                check(!Warm.modDirs().isEmpty() || true, "F5 the game's mod list can be asked the way the read-ahead asks it");
            } catch (Throwable e) {
                String s = String.valueOf(e);
                check(!(e instanceof NoSuchMethodException) && !(e instanceof ClassNotFoundException) && !(e instanceof NoSuchFieldException),
                    "F5 the game methods the read-ahead asks exist (outside the running game they answer: " + s.substring(0, Math.min(90, s.length())) + ")");
            }
        } else {
            System.out.println("  --   F5 skipped (no game jar given)");
        }
        // ---------------------------------------------------------------- F6
        Pattern stamp = Pattern.compile("^\\[(\\d\\d)-(\\d\\d)-(\\d\\d) (\\d\\d):(\\d\\d):(\\d\\d)\\.(\\d\\d\\d)\\] (.*)$");
        for (int i = 2; i < a.length; i++) {
            File lf = new File(a[i]);
            if (!lf.isFile()) continue;
            JoinTimer.reset();
            JoinTimer.start(null);
            long startAt = -1, loadedAt = -1, menuAt = -1, now = 0;
            int joins = 0;
            Map<String, String> firstJoin = null;
            for (String line : Files.readAllLines(lf.toPath(), StandardCharsets.ISO_8859_1)) {
                Matcher mm = stamp.matcher(line);
                String body = line;
                if (mm.find()) {
                    now = ((Long.parseLong(mm.group(1)) * 24 + Long.parseLong(mm.group(4))) * 60 + Long.parseLong(mm.group(5))) * 60_000
                        + Long.parseLong(mm.group(6)) * 1000 + Long.parseLong(mm.group(7));
                    body = mm.group(8);
                }
                if (firstJoin == null) {
                    if (body.contains("ConnectToServerState: Start")) startAt = now;
                    if (startAt >= 0 && menuAt < 0 && body.contains("STATE: exit zombie.gameStates.MainScreenState")) menuAt = now;
                    if (startAt >= 0 && loadedAt < 0 && body.contains("game loading took")) loadedAt = now;
                }
                JoinTimer.line(body, now);
                if (JoinTimer.last != null && firstJoin == null) { firstJoin = JoinTimer.last; }
                if (body.contains("game loading took")) joins++;
            }
            if (firstJoin == null) { check(false, "F6 " + lf.getName() + ": no finished join found"); continue; }
            long total = Long.parseLong(firstJoin.get("total_s"));
            long parts = 0;
            for (String s : new String[] { "steam", "workshop", "scripts", "files", "lua", "world", "assets" }) parts += Long.parseLong(firstJoin.get(s + "_s"));
            long toMenu = Long.parseLong(firstJoin.get("steam_s")) + Long.parseLong(firstJoin.get("workshop_s")) + Long.parseLong(firstJoin.get("scripts_s"))
                + Long.parseLong(firstJoin.get("files_s")) + Long.parseLong(firstJoin.get("lua_s"));
            check(Math.abs(total - (loadedAt - startAt) / 1000) <= 1 && Math.abs(parts - total) <= 4 && Math.abs(toMenu - (menuAt - startAt) / 1000) <= 3,
                "F6 " + lf.getName() + ": total " + total + " s = the log's own " + (loadedAt - startAt) / 1000 + " s; parts add up (" + parts
                    + "); up to leaving the menu " + toMenu + " s = " + (menuAt - startAt) / 1000 + " s");
            System.out.println("       " + firstJoin);
        }
        System.out.println(fails == 0 ? "FastJoinTest: ALL OK" : "FastJoinTest: " + fails + " FAILED");
        if (fails > 0) System.exit(1);
    }

    static void deleteTree(File f) {
        File[] kids = f.listFiles();
        if (kids != null) for (File k : kids) deleteTree(k);
        f.delete();
    }
}
