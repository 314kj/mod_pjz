package cookie.slicer.helper;

import java.lang.instrument.ClassFileTransformer;
import java.security.ProtectionDomain;
import java.util.ArrayList;
import java.util.List;

/**
 * Points one place in the game at LogoHook when the game loads the class (helper 1.7.0):
 *  - zombie/gameStates/TISLogoState.update: Mouse.isLeftDown() x1
 *    (the game's own "the player clicked, leave the logo screens" question, asked every frame)
 * The place must be found exactly once, else the class keeps the game's own code. Nothing else in the
 * class changes: the logo screens end the way they end when the player clicks.
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
final class LogoPatcher implements ClassFileTransformer {
    static final String HOOK = "cookie/slicer/helper/LogoHook";
    static final String LOGO = "zombie/gameStates/TISLogoState";

    static volatile String state = "wait"; // wait (class not loaded yet) / on / failed: ...

    static List<ClassPatch.Redirect> plan(String cls) {
        List<ClassPatch.Redirect> rs = new ArrayList<>();
        if (LOGO.equals(cls)) {
            rs.add(new ClassPatch.Redirect("update", "()Lzombie/gameStates/GameStateMachine$StateAction;", ClassPatch.INVOKESTATIC,
                "zombie/input/Mouse", "isLeftDown", "()Z", null, 1, "logoClick", "()Z"));
        }
        return rs;
    }

    static byte[] patch(String cls, byte[] bytes) {
        return new ClassPatch(bytes).apply(plan(cls), HOOK);
    }

    @Override
    public byte[] transform(ClassLoader loader, String className, Class<?> redefined,
                            ProtectionDomain pd, byte[] bytes) {
        if (redefined != null || !LOGO.equals(className)) return null;
        try {
            byte[] out = patch(className, bytes);
            state = "on";
            System.out.println("[CookieSlicerHelper] logo skip: on");
            return out;
        } catch (Throwable t) {
            state = "failed: " + t.getMessage();
            System.out.println("[CookieSlicerHelper] logo skip: the game keeps its own logo screens: " + t.getMessage());
            return null;
        }
    }
}
