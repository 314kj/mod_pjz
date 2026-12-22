package cookie.slicer.helper;

import java.util.Map;

import zombie.input.Mouse;

/**
 * Where the logo screens ask "did the player click?", after LogoPatcher (helper 1.7.0).
 * With the skip on the answer is yes at once, so the game leaves the logo screens through its own
 * "the player clicked" path (a few seconds sooner at the main menu). With it off (logo.txt
 * "logo=0" next to the jar, or another optimizer that does the same) the answer is the game's own.
 * The first time the game asks is also when the start of the game is timed (pc file: boot_ms).
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
public final class LogoHook {
    static final String SWITCH_FILE = "logo.txt";
    static final long T0 = System.currentTimeMillis();

    static volatile boolean want = true;   // the player's switch
    static volatile boolean aside;         // another optimizer skips the logos itself
    static volatile long asked;            // how often the game asked
    static volatile long bootMs = -1;      // helper start -> logo screens
    static volatile long skipped;          // answers changed to "yes"

    private LogoHook() {}

    /** TISLogoState.update: Mouse.isLeftDown(), every frame of the logo screens */
    public static boolean logoClick() {
        if (asked++ == 0) bootMs = System.currentTimeMillis() - T0;
        if (!decide(want, aside)) return Mouse.isLeftDown();
        skipped++;
        return true;
    }

    static boolean decide(boolean want, boolean aside) {
        return want && !aside;
    }

    /** every 2 s from the helper thread */
    static void status(Map<String, String> m) {
        String s = LogoPatcher.state;
        m.put("logo_skip", !"on".equals(s) ? s : !want ? "off" : aside ? "aside" : "on");
        m.put("logo_next", want ? "1" : "0");
        if (bootMs >= 0) m.put("boot_ms", Long.toString(bootMs));
    }
}
