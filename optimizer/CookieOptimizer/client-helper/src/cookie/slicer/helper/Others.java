package cookie.slicer.helper;

import java.io.File;
import java.io.IOException;
import java.lang.instrument.Instrumentation;
import java.lang.management.ManagementFactory;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

/**
 * Other speed-up tools in the same game (helper 1.6.0). A player may run another optimizer's
 * Java part next to ours (Chad Optimizer, PZ4CPU). Both would then change the same places of
 * the game, which nobody has tested together. So: one optimizer per job. Where the other tool
 * does the same job, ours stands aside and the game's own code (plus the other tool) runs:
 *   Chad Optimizer  speed (events, repeated errors, entity lists), smooth (map pieces per
 *                   frame, zombies in 3D), loadbox (the box on the loading screen)
 *   PZ4CPU          smooth (it changes the queue our map-piece budget reads)
 * Everything else of ours stays: the numbers, RAM, the shader, the room fix, the freeze watch.
 *
 * Found by: the -javaagent jars the game was started with (names only) and, for tools loaded
 * another way, whether their classes are in this game (looked up by name; nothing of theirs is
 * read or changed). The player can ask to keep ours on anyway: "keep=1" in others.txt next to
 * the jar (request keep_mine=1), used from the next start for the parts set up at start.
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
public final class Others {
    static final String FILE = "others.txt";
    static final String[] CHAD_CLASSES = { "chad.boot.ChadBoot" };

    static volatile String kinds = "";    // "chad", "pz4cpu", "chad,pz4cpu"
    static volatile String agents = "";   // the other agents' jar names
    static volatile boolean keep;         // the player wants ours on next to them
    private static volatile Set<String> aside = new LinkedHashSet<>();
    private static Instrumentation inst;
    private static int looks;
    private static long startedAt;

    private Others() {}

    // ---------------------------------------------------------------- pure parts (tested)

    /** jar file names of every -javaagent in the JVM's arguments and JAVA_TOOL_OPTIONS, ours left out */
    static List<String> agentJars(List<String> jvmArgs, String toolOptions) {
        List<String> out = new ArrayList<>();
        List<String> texts = new ArrayList<>(jvmArgs == null ? new ArrayList<>() : jvmArgs);
        if (toolOptions != null) texts.add(toolOptions);
        for (String a : texts) {
            if (a == null) continue;
            String low = a.toLowerCase(Locale.ROOT);
            int from = 0;
            while (true) {
                int i = low.indexOf("-javaagent:", from);
                if (i < 0) break;
                int start = i + "-javaagent:".length();
                int end = low.indexOf(".jar", start);
                if (end < 0) break;
                String path = a.substring(start, end + 4).replace("\"", "").replace('\\', '/');
                String name = path.substring(path.lastIndexOf('/') + 1);
                if (!name.toLowerCase(Locale.ROOT).contains("cookieslicer") && !out.contains(name)) out.add(name);
                from = end + 4;
            }
        }
        return out;
    }

    /** which known optimizers these are: by jar name, or (chad) by its classes being present */
    static String kindsOf(List<String> jars, boolean chadClasses) {
        boolean chad = chadClasses, pz4 = false;
        for (String j : jars) {
            String n = j.toLowerCase(Locale.ROOT);
            if (n.contains("chad")) chad = true;
            if (n.contains("pz4cpu")) pz4 = true;
        }
        if (chad && pz4) return "chad,pz4cpu";
        return chad ? "chad" : pz4 ? "pz4cpu" : "";
    }

    /** the parts of ours that stand aside for these */
    static Set<String> asideFor(String kinds, boolean keep) {
        Set<String> s = new LinkedHashSet<>();
        if (keep || kinds == null) return s;
        if (kinds.contains("chad")) { s.add("speed"); s.add("smooth"); s.add("loadbox"); s.add("logo"); s.add("join"); }
        if (kinds.contains("pz4cpu")) s.add("smooth");
        return s;
    }

    // ---------------------------------------------------------------- this game

    static boolean aside(String part) {
        return aside.contains(part);
    }

    static boolean classPresent(String name) {
        try {
            Class.forName(name, false, ClassLoader.getSystemClassLoader());
            return true;
        } catch (Throwable t) {
            return false;
        }
    }

    /** at the game's start, before any game class is changed */
    static void early(Instrumentation i, File stateDir) {
        inst = i;
        startedAt = System.currentTimeMillis();
        try {
            if (stateDir != null) {
                File f = new File(stateDir, FILE);
                keep = f.isFile() && "1".equals(Helper.read(f).get("keep"));
            }
            List<String> jars = agentJars(ManagementFactory.getRuntimeMXBean().getInputArguments(), System.getenv("JAVA_TOOL_OPTIONS"));
            agents = String.join(",", jars);
            boolean chad = false;
            for (String c : CHAD_CLASSES) chad |= classPresent(c);
            apply(kindsOf(jars, chad));
        } catch (Throwable t) {
            System.out.println("[CookieSlicerHelper] other tools not checked (ours runs as usual): " + t);
        }
    }

    /**
     * Every 2 s from the helper thread. A tool started by a loader (not on the JVM's own list)
     * shows up later: looked for 20 s and 90 s after the start among the classes in the game.
     */
    static void tick() {
        if (inst == null || looks >= 2 || kinds.contains("chad")) return;
        long age = System.currentTimeMillis() - startedAt;
        if (age < (looks == 0 ? 20_000 : 90_000)) return;
        looks++;
        try {
            boolean chad = false;
            for (Class<?> c : inst.getAllLoadedClasses()) {
                String n = c.getName();
                if (n.startsWith("chad.boot.") || n.startsWith("chad.agent.")) { chad = true; break; }
            }
            if (chad) apply(kinds.isEmpty() ? "chad" : "chad," + kinds);
        } catch (Throwable ignored) {
            // nothing found = nothing changes
        }
    }

    /** sets who stands aside; parts already set up switch to the game's own way at once */
    static synchronized void apply(String k) {
        Set<String> before = aside;
        kinds = k == null ? "" : k;
        Set<String> now = asideFor(kinds, keep);
        aside = now;
        if (now.equals(before)) return;
        boolean speed = now.contains("speed");
        if (Helper.speedPatching) SpeedHooks.setWant(!speed && Helper.wantSpeed);
        SmoothHooks.aside = now.contains("smooth");
        LoadHook.aside = now.contains("loadbox");
        LogoHook.aside = now.contains("logo");
        JoinHooks.aside = now.contains("join");
        System.out.println("[CookieSlicerHelper] other optimizer in this game: " + (kinds.isEmpty() ? "none" : kinds)
            + (now.isEmpty() ? (keep && !kinds.isEmpty() ? " (kept on by the player: ours runs too)" : "")
                : "; standing aside (the game's own code there): " + String.join(", ", now)));
    }

    /** the window's switch: keep ours on next to the other tool (1) or stand aside (0) */
    static String setKeep(boolean on, File stateDir) {
        if (stateDir == null) return "failed: helper folder unknown";
        try {
            Files.write(new File(stateDir, FILE).toPath(), ("keep=" + (on ? 1 : 0) + "\n").getBytes(StandardCharsets.UTF_8));
        } catch (IOException e) {
            return "failed: " + e.getMessage();
        }
        keep = on;
        apply(kinds);
        return "ok";
    }

    static void status(Map<String, String> m) {
        if (!agents.isEmpty()) m.put("other_agents", agents);
        if (kinds.isEmpty()) return;
        m.put("others", kinds);
        m.put("others_keep", keep ? "1" : "0");
        m.put("aside", String.join(",", aside));
    }

    /** tests */
    static synchronized void reset() {
        kinds = agents = "";
        keep = false;
        aside = new LinkedHashSet<>();
        looks = 0;
        inst = null;
        SmoothHooks.aside = false;
        LoadHook.aside = false;
    }
}
