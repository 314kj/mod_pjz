package cookie.slicer.helper;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * How long each part of joining a server took (1.8.0), read from the game's own log lines
 * as ConsoleWatch passes them by: asking Steam, Workshop downloads, loading the mods
 * (scripts, checking files, Lua), loading the world. The last join goes to
 * Zomboid/Lua/CookieSlicer_join.txt and one line per join to CookieSlicer_joins.txt, so
 * the window can say where the time went and whether a change made it faster. While a
 * join is running, the part it is in (and since when) is kept for the loading-screen box
 * and for "where did it stop last time". Times come from when the lines were read, so
 * they are right to about a second. Only reads.
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
final class JoinTimer {
    static final String FILE = "CookieSlicer_join.txt";
    static final String HISTORY = "CookieSlicer_joins.txt";
    static final int KEEP = 30;

    // parts, in the order they happen
    static final String STEAM = "steam", WORKSHOP = "workshop", SCRIPTS = "scripts", FILES = "files",
        LUA = "lua", WORLD = "world", ASSETS = "assets", DONE = "done";
    private static final String[] ORDER = { STEAM, WORKSHOP, SCRIPTS, FILES, LUA, WORLD, ASSETS };

    private static final Pattern START = Pattern.compile("ConnectToServerState: Start");
    private static final Pattern ITEM_WAIT = Pattern.compile("item state CheckItemState -> (?:SubscribePending|DownloadPending) ID=(\\d+)");
    private static final Pattern ITEM_DONE = Pattern.compile("onItemDownloaded itemID=(\\d+)");
    private static final Pattern ITEM_ANY = Pattern.compile("ConnectToServerState: ");
    private static final Pattern ANIM = Pattern.compile("AdvancedAnimator");
    private static final Pattern LUA_LINE = Pattern.compile(": Lua\\s");
    private static final Pattern MENU_EXIT = Pattern.compile("STATE: exit zombie\\.gameStates\\.MainScreenState");
    private static final Pattern ASSETS_START = Pattern.compile("bWaitForAssetLoadingToFinish2 start");
    private static final Pattern LOADED = Pattern.compile("game loading took (\\d+) seconds");

    private static String stage = "";
    private static long stageSince, joinStart;
    private static final Map<String, Long> spent = new LinkedHashMap<>();
    private static final Set<String> waited = new HashSet<>(), downloaded = new HashSet<>();
    private static boolean sawItems;
    private static volatile File luaDir;
    static volatile Map<String, String> last; // the last finished join (for tests and the pc file)

    private JoinTimer() {}

    static void start(File lua) { luaDir = lua; }

    /** every log line, in order (from ConsoleWatch) */
    static synchronized void line(String line, long now) {
        if (START.matcher(line).find()) {
            spent.clear();
            waited.clear();
            downloaded.clear();
            sawItems = false;
            joinStart = now;
            stage = STEAM;
            stageSince = now;
            return;
        }
        if (stage.isEmpty() || DONE.equals(stage)) return;
        Matcher m;
        if (STEAM.equals(stage) || WORKSHOP.equals(stage)) {
            if ((m = ITEM_WAIT.matcher(line)).find()) {
                waited.add(m.group(1));
                to(WORKSHOP, now);
                return;
            }
            if ((m = ITEM_DONE.matcher(line)).find()) { downloaded.add(m.group(1)); return; }
            if (ITEM_ANY.matcher(line).find()) { sawItems = true; return; }
            // the first other line after the item list: the game has started loading the server's mods
            if (sawItems && !MENU_EXIT.matcher(line).find()) to(SCRIPTS, now);
        }
        if (SCRIPTS.equals(stage) && ANIM.matcher(line).find()) { to(FILES, now); return; }
        if (FILES.equals(stage) && LUA_LINE.matcher(line).find()) { to(LUA, now); return; }
        if (MENU_EXIT.matcher(line).find()) { to(WORLD, now); return; }
        if (WORLD.equals(stage) && ASSETS_START.matcher(line).find()) { to(ASSETS, now); return; }
        if ((WORLD.equals(stage) || ASSETS.equals(stage)) && LOADED.matcher(line).find()) {
            to(DONE, now);
            finish(now);
        }
    }

    private static void to(String next, long now) {
        if (next.equals(stage)) return;
        spent.merge(stage, Math.max(0, now - stageSince), Long::sum);
        stage = next;
        stageSince = now;
    }

    /** the part a running join is in ("" = no join running) */
    static synchronized String stage() { return DONE.equals(stage) ? "" : stage; }

    static synchronized long stageSince() { return stageSince; }

    static synchronized int itemsWaited() { return waited.size(); }

    private static void finish(long now) {
        Map<String, String> m = new LinkedHashMap<>();
        m.put("t", Long.toString(now));
        m.put("helper", Helper.VERSION);
        long total = now - joinStart;
        m.put("total_s", secs(total));
        String slowest = "";
        long worst = -1;
        for (String s : ORDER) {
            long ms = spent.getOrDefault(s, 0L);
            m.put(s + "_s", secs(ms));
            if (ms > worst) { worst = ms; slowest = s; }
        }
        m.put("slowest", slowest);
        m.put("items", Integer.toString(waited.size()));
        m.put("together", JoinPatcher.hooked == 1 && JoinHooks.want && !JoinHooks.aside ? "1" : "0");
        m.put("ahead", Integer.toString(JoinHooks.started));
        Warm.report(m);
        last = m;
        File dir = luaDir;
        if (dir != null) {
            try {
                Helper.write(new File(dir, FILE), m);
                history(new File(dir, HISTORY), m);
            } catch (IOException ignored) {
                // only a report
            }
        }
        Warm.remember(); // the mods of this server: read ahead at the next game start
    }

    /** one line per join, the newest last; only the last KEEP are kept */
    static void history(File f, Map<String, String> m) throws IOException {
        List<String> lines = new ArrayList<>();
        if (f.isFile()) lines.addAll(Files.readAllLines(f.toPath(), StandardCharsets.UTF_8));
        StringBuilder sb = new StringBuilder();
        for (Map.Entry<String, String> e : m.entrySet()) {
            if (sb.length() > 0) sb.append(';');
            sb.append(e.getKey()).append('=').append(e.getValue());
        }
        lines.add(sb.toString());
        while (lines.size() > KEEP) lines.remove(0);
        Files.write(f.toPath(), lines, StandardCharsets.UTF_8);
    }

    private static String secs(long ms) { return Long.toString(Math.round(ms / 1000.0)); }

    /** for tests */
    static synchronized void reset() {
        stage = "";
        stageSince = 0;
        joinStart = 0;
        spent.clear();
        waited.clear();
        downloaded.clear();
        sawItems = false;
        last = null;
    }
}
