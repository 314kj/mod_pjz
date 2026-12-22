package cookie.slicer.helper;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Map;

/**
 * Which memory cleaner the game starts with next time (helper 1.7.0): the game's own (ZGC on
 * Windows 10 and later) or G1, which uses less processor and a little less RAM but stops the game
 * for a moment each time it cleans. The start script (run.ps1 / the Linux start line) reads gc.txt
 * next to the jar ("gc=g1") and adds "-XX:-UseZGC -XX:+UseG1GC" after the game's own settings; a
 * plain "+UseG1GC" next to the game's "+UseZGC" would stop Java from starting.
 *
 * Safety: before a start with G1 the script leaves gc_try.txt; this class removes it as soon as the
 * helper runs (= Java started). When the script finds the file still there at the next start, Java
 * did not start with G1: it goes back to the game's own cleaner and writes "gc=default" with
 * "note=failed". The helper's RAM tuning (RamTune) only works with ZGC and stays off with G1.
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
final class GcChoice {
    static final String FILE = "gc.txt", TRY_FILE = "gc_try.txt";

    static volatile String note;

    private GcChoice() {}

    /** at the helper's start: Java is running, so the try (if any) worked */
    static void started(File stateDir) {
        if (stateDir == null) return;
        try {
            Files.deleteIfExists(new File(stateDir, TRY_FILE).toPath());
        } catch (IOException | RuntimeException ignored) {
            // the script will go back to the game's own cleaner: safe, only not what was chosen
        }
    }

    /** "g1" or "default" */
    static String normal(String v) {
        return v != null && "g1".equalsIgnoreCase(v.trim()) ? "g1" : "default";
    }

    /** what gc.txt says for the next start, and the script's note ("failed" after a start that did not work) */
    static String[] saved(File stateDir) {
        if (stateDir == null) return new String[] {"default", ""};
        File f = new File(stateDir, FILE);
        if (!f.isFile()) return new String[] {"default", ""};
        Map<String, String> r = Helper.read(f);
        String n = r.get("note");
        return new String[] {normal(r.get("gc")), n == null ? "" : n.trim()};
    }

    /** the window's switch */
    static void set(String choice, File stateDir) {
        if (stateDir == null) {
            note = "failed: helper folder unknown";
            return;
        }
        String c = normal(choice);
        try {
            Files.write(new File(stateDir, FILE).toPath(), ("gc=" + c + "\n").getBytes(StandardCharsets.UTF_8));
            note = "ok";
            System.out.println("[CookieSlicerHelper] memory cleaner from the next start: " + ("g1".equals(c) ? "G1" : "the game's own"));
        } catch (IOException e) {
            note = "failed: " + e.getMessage();
        }
    }

    /** every 2 s from the helper thread */
    static void status(Map<String, String> m, File stateDir) {
        String[] s = saved(stateDir);
        m.put("gc_next", s[0]);
        if (!s[1].isEmpty()) m.put("gc_start_note", s[1]);
        if (note != null) m.put("gc_note", note);
    }
}
