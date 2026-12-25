package cookie.slicer.helper;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;
import java.nio.file.FileVisitResult;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.attribute.BasicFileAttributes;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Reads the last server's mod files once, in the background, while the player is still at
 * the main menu (1.8.0). Joining makes the game read thousands of small mod files (item
 * scripts, animation lists, Lua); straight after the PC or the game started they come
 * from the disk one by one, which was most of the wait in the logs we measured. Read once
 * here, Windows keeps them in memory and the game gets them at once. Nothing is changed
 * and nothing is kept by us: the files are only read and dropped, on slow threads.
 *
 * Which folders: after a join the folders of the server's mods are written to warm.txt
 * next to the jar (remember); the next game start reads them (start).
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
final class Warm {
    static final String LIST_FILE = "warm.txt";
    static final long SMALL_MAX = 2L << 20;        // text files over 2 MB are left to the game
    static final long BUDGET_BYTES = 1500L << 20;  // at most this much is read in all
    static final int THREADS = 2;
    static final String[] FOLDERS = { "media/scripts", "media/AnimSets", "media/actiongroups", "media/lua" };

    static volatile boolean want = true;
    static volatile String state = "off";          // off, none (no list yet), waiting, reading, done, stopped
    static final AtomicInteger files = new AtomicInteger();
    static final AtomicLong bytes = new AtomicLong();
    static volatile long tookMs = -1;
    private static volatile boolean stop;
    private static volatile boolean go;
    private static volatile File stateDir;

    private Warm() {}

    /** game start: wait for the main menu (or 60 s), then read */
    static void start(File dir) {
        stateDir = dir;
        if (!want || dir == null) return;
        List<String> dirs = list(new File(dir, LIST_FILE));
        if (dirs.isEmpty()) { state = "none"; return; }
        state = "waiting";
        Thread t = new Thread(() -> {
            try {
                long until = System.currentTimeMillis() + 60_000;
                while (!go && System.currentTimeMillis() < until) Thread.sleep(250);
                run(dirs, THREADS);
            } catch (Throwable ignored) {
                state = "stopped";
            }
        }, "CookieSlicer-Warm");
        t.setDaemon(true);
        t.setPriority(Thread.MIN_PRIORITY);
        t.start();
    }

    /** log lines (from ConsoleWatch): the main menu is up = start reading */
    static void line(String line) {
        if (!go && line.contains("STATE: exit zombie.gameStates.TermsOfServiceState")) go = true;
    }

    static void stop() { stop = true; }

    static List<String> list(File f) {
        List<String> out = new ArrayList<>();
        if (!f.isFile()) return out;
        try {
            for (String s : Files.readAllLines(f.toPath(), StandardCharsets.UTF_8)) {
                s = s.trim();
                if (!s.isEmpty() && !s.startsWith("#")) out.add(s);
            }
        } catch (IOException ignored) {
            // no list = nothing to read
        }
        return out;
    }

    /** reads the files, in the order the game will want them (all scripts, then animation lists, then Lua) */
    static void run(List<String> dirs, int threads) throws InterruptedException {
        long t0 = System.currentTimeMillis();
        state = "reading";
        List<Path> todo = new ArrayList<>();
        for (String folder : FOLDERS) {
            for (String d : dirs) {
                if (stop) break;
                collect(new File(d, folder).toPath(), todo);
            }
        }
        AtomicInteger next = new AtomicInteger();
        List<Thread> ts = new ArrayList<>();
        for (int i = 0; i < Math.max(1, threads); i++) {
            Thread t = new Thread(() -> {
                byte[] buf = new byte[64 * 1024];
                while (!stop && bytes.get() < BUDGET_BYTES) {
                    int k = next.getAndIncrement();
                    if (k >= todo.size()) return;
                    readOne(todo.get(k), buf);
                }
            }, "CookieSlicer-Warm-" + i);
            t.setDaemon(true);
            t.setPriority(Thread.MIN_PRIORITY);
            t.start();
            ts.add(t);
        }
        for (Thread t : ts) t.join();
        tookMs = System.currentTimeMillis() - t0;
        state = stop ? "stopped" : "done";
        System.out.println("[CookieSlicerHelper] join: read ahead " + files.get() + " mod files (" + (bytes.get() >> 20)
            + " MB) in " + (tookMs / 1000) + " s");
    }

    private static void collect(Path root, List<Path> out) {
        if (!Files.isDirectory(root)) return;
        try {
            Files.walkFileTree(root, new SimpleFileVisitor<Path>() {
                @Override public FileVisitResult visitFile(Path p, BasicFileAttributes a) {
                    if (stop) return FileVisitResult.TERMINATE;
                    if (a.isRegularFile() && a.size() <= SMALL_MAX && wanted(p.getFileName().toString())) out.add(p);
                    return FileVisitResult.CONTINUE;
                }
                @Override public FileVisitResult visitFileFailed(Path p, IOException e) { return FileVisitResult.CONTINUE; }
            });
        } catch (IOException ignored) {
            // a folder that cannot be read is left to the game
        }
    }

    static boolean wanted(String name) {
        String n = name.toLowerCase(Locale.ROOT);
        return n.endsWith(".lua") || n.endsWith(".txt") || n.endsWith(".xml") || n.endsWith(".json");
    }

    private static void readOne(Path p, byte[] buf) {
        try (InputStream in = Files.newInputStream(p)) {
            long n = 0;
            int r;
            while ((r = in.read(buf)) > 0) n += r;
            files.incrementAndGet();
            bytes.addAndGet(n);
        } catch (IOException ignored) {
            // the game reads it itself
        }
    }

    /** into the join report */
    static void report(Map<String, String> m) {
        m.put("warm", state);
        m.put("warm_files", Integer.toString(files.get()));
        m.put("warm_mb", Long.toString(bytes.get() >> 20));
        if (tookMs >= 0) m.put("warm_s", Long.toString(Math.round(tookMs / 1000.0)));
    }

    // ---------------------------------------------------------------- after a join: which folders

    /** the folders of the mods the game has loaded now (the server's), for the next start */
    static void remember() {
        File dir = stateDir;
        if (dir == null || !want) return;
        try {
            Set<String> dirs = modDirs();
            if (dirs.isEmpty()) return;
            Files.write(new File(dir, LIST_FILE).toPath(), dirs, StandardCharsets.UTF_8);
        } catch (Throwable t) {
            System.out.println("[CookieSlicerHelper] join: mod folders not noted (the game runs as usual): " + t);
        }
    }

    /** asked from the game the same way its own animation loader asks (mod ids, then each mod's two folders) */
    static Set<String> modDirs() throws Exception {
        Set<String> out = new LinkedHashSet<>();
        Class<?> zfs = Class.forName("zombie.ZomboidFileSystem");
        Object fs = zfs.getField("instance").get(null);
        Method details = Class.forName("zombie.gameStates.ChooseGameInfo").getMethod("getAvailableModDetails", String.class);
        // the game's own folder too: its animation lists are only read when joining a server
        try {
            File media = (File) zfs.getMethod("getMediaRootFile").invoke(fs);
            if (media != null && media.getParentFile() != null) out.add(media.getParentFile().getPath());
        } catch (Throwable ignored) {
            // the mods' folders are still worth it
        }
        List<?> ids = new ArrayList<>((List<?>) zfs.getMethod("getModIDs").invoke(fs));
        for (Object id : ids) {
            Object mod = details.invoke(null, String.valueOf(id));
            if (mod == null) continue;
            for (String getter : new String[] { "getCommonDir", "getVersionDir" }) {
                Object d = mod.getClass().getMethod(getter).invoke(mod);
                if (d != null && !String.valueOf(d).isEmpty()) out.add(String.valueOf(d));
            }
        }
        return out;
    }

    /** for tests */
    static void reset() {
        stop = false;
        go = false;
        state = "off";
        files.set(0);
        bytes.set(0);
        tookMs = -1;
    }
}
