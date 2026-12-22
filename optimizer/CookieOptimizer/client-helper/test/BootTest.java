package cookie.slicer.helper;

import java.io.File;
import java.lang.reflect.Field;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.HashMap;
import java.util.Map;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/**
 * Helper 1.7.0: logo skip and the memory-cleaner choice.
 *  G1-G6  gc.txt: what counts as G1, what is saved, the script's "failed" note, the try file is
 *         removed when the helper starts, pc file keys
 *  L1-L3  logo skip: when the answer is changed (switch, another optimizer), pc file keys
 *  P1-P3  (with the game's jar) the place in the real TISLogoState is found once, at most 3 bytes
 *         change, the original is gone; with a folder argument the patched class is written there
 *  R1-R3  ("run", on the game's Java with the patched class in front of the game's jar) the patched
 *         class passes Java's bytecode check, and one update() of a logo screen leaves the screens
 *         the way a click does (stage 3, "continue"), without asking the mouse
 * Usage: BootTest <out dir> [projectzomboid.jar [patched classes dir]]  |  BootTest run
 */
public final class BootTest {
    static int fails;

    static void check(boolean ok, String what) {
        System.out.println((ok ? "  ok   " : "  FAIL ") + what);
        if (!ok) fails++;
    }

    static void gc(File dir) throws Exception {
        System.out.println("memory cleaner choice");
        check("g1".equals(GcChoice.normal("g1")) && "g1".equals(GcChoice.normal(" G1 ")) && "default".equals(GcChoice.normal("zgc"))
            && "default".equals(GcChoice.normal(null)) && "default".equals(GcChoice.normal("")), "G1 only \"g1\" means G1, anything else the game's own");
        String[] s = GcChoice.saved(dir);
        check("default".equals(s[0]) && s[1].isEmpty() && "default".equals(GcChoice.saved(null)[0]), "G2 no file: the game's own");
        GcChoice.set("g1", dir);
        s = GcChoice.saved(dir);
        check("g1".equals(s[0]) && "ok".equals(GcChoice.note)
            && "gc=g1\n".equals(new String(Files.readAllBytes(new File(dir, GcChoice.FILE).toPath()), StandardCharsets.UTF_8)), "G3 chosen in the window: gc=g1 on its own line (what the start scripts look for)");
        Files.write(new File(dir, GcChoice.FILE).toPath(), "gc=default\nnote=failed\n".getBytes(StandardCharsets.UTF_8));
        s = GcChoice.saved(dir);
        check("default".equals(s[0]) && "failed".equals(s[1]), "G4 after a start that did not work: the game's own again, with the note");
        File t = new File(dir, GcChoice.TRY_FILE);
        Files.write(t.toPath(), "try=g1\n".getBytes(StandardCharsets.UTF_8));
        GcChoice.started(dir);
        GcChoice.started(dir);
        GcChoice.started(null);
        check(!t.exists(), "G5 the helper started = Java started: the try file is gone (twice / no folder is fine)");
        Map<String, String> m = new HashMap<>();
        GcChoice.status(m, dir);
        check("default".equals(m.get("gc_next")) && "failed".equals(m.get("gc_start_note")) && "ok".equals(m.get("gc_note")), "G6 pc file keys: " + m);
        GcChoice.set("default", dir);
        GcChoice.set("x", null);
        check("default".equals(GcChoice.saved(dir)[0]) && GcChoice.saved(dir)[1].isEmpty() && GcChoice.note.startsWith("failed"), "G7 back to the game's own clears the note; no folder = says failed");
    }

    static void logo() {
        System.out.println("logo skip");
        check(LogoHook.decide(true, false) && !LogoHook.decide(false, false) && !LogoHook.decide(true, true) && !LogoHook.decide(false, true),
            "L1 the answer changes only with the switch on and no other optimizer doing it");
        Map<String, String> m = new HashMap<>();
        LogoHook.status(m);
        check("wait".equals(m.get("logo_skip")) && "1".equals(m.get("logo_next")) && !m.containsKey("boot_ms"), "L2 before the game shows its logos: " + m);
        check(Others.asideFor("chad", false).contains("logo") && !Others.asideFor("pz4cpu", false).contains("logo")
            && !Others.asideFor("chad", true).contains("logo"), "L3 stands aside for an optimizer that skips the logos itself, unless kept");
    }

    static void real(String jar, String outDir) throws Exception {
        System.out.println("game class (" + jar + ")");
        String c = LogoPatcher.LOGO;
        try (ZipFile z = new ZipFile(jar)) {
            byte[] in = z.getInputStream(new ZipEntry(c + ".class")).readAllBytes();
            byte[] out;
            try {
                out = LogoPatcher.patch(c, in);
            } catch (Throwable t) {
                check(false, "P1 " + c + ": " + t.getMessage());
                return;
            }
            check(true, "P1 " + c + ": the place was found once");
            int changed = SmoothTest.changedBytes(in, out);
            check(changed > 0 && changed <= 3, "P2 " + changed + " code bytes changed (at most 3), size " + in.length + " -> " + out.length);
            boolean gone;
            try {
                LogoPatcher.patch(c, out);
                gone = false;
            } catch (IllegalStateException e) {
                gone = e.getMessage().contains("found 0");
            }
            check(gone, "P3 the game's original is no longer there");
            if (outDir != null) {
                File f = new File(outDir, c + ".class");
                f.getParentFile().mkdirs();
                Files.write(f.toPath(), out);
            }
        }
    }

    /** the patched TISLogoState is in front of the game's jar on the class path */
    static void run() throws Exception {
        System.out.println("patched logo screen on the game's Java " + System.getProperty("java.version"));
        Class<?> k = Class.forName("zombie.gameStates.TISLogoState"); // loads, checks the bytecode, runs the static part
        check(true, "R1 the patched class passes Java's bytecode check");
        Field uf = Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe");
        uf.setAccessible(true);
        Object unsafe = uf.get(null);
        Object screen = unsafe.getClass().getMethod("allocateInstance", Class.class).invoke(unsafe, k); // no textures, no window
        Field stage = k.getDeclaredField("stage");
        long before = LogoHook.skipped;
        Object action = k.getMethod("update").invoke(screen);
        check(stage.getInt(screen) == 3 && "Continue".equals(String.valueOf(action)) && LogoHook.skipped == before + 1 && LogoHook.bootMs >= 0,
            "R2 one update: stage " + stage.getInt(screen) + ", " + action + " = left the way a click leaves (boot_ms " + LogoHook.bootMs + ")");
        Map<String, String> m = new HashMap<>();
        LogoHook.status(m);
        check(m.containsKey("boot_ms") && "1".equals(m.get("logo_next")), "R3 pc file has the start time: " + m);
    }

    public static void main(String[] a) throws Exception {
        if (a.length > 0 && "run".equals(a[0])) {
            run();
        } else {
            File dir = new File(a[0], "boot");
            dir.mkdirs();
            for (File f : dir.listFiles()) f.delete();
            gc(dir);
            logo();
            if (a.length > 1) real(a[1], a.length > 2 ? a[2] : null);
        }
        System.out.println(fails == 0 ? "BootTest: all ok" : "BootTest: " + fails + " FAILED");
        System.exit(fails == 0 ? 0 : 1);
    }
}
