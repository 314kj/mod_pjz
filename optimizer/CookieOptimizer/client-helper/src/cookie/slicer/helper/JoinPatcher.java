package cookie.slicer.helper;

import java.lang.instrument.ClassFileTransformer;
import java.security.ProtectionDomain;
import java.util.ArrayList;
import java.util.List;

/**
 * Joining a server (1.8.0): the game asks Steam for the server's Workshop items one at a
 * time and waits for each before it looks at the next. This points the one "how many
 * items" call in ConnectToServerState.WorkshopUpdate() at JoinHooks, which lets the items
 * further down the list start too (each item still runs the game's own steps). If the
 * call is not found exactly once (a game update changed the method) the class keeps the
 * game's own code.
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
final class JoinPatcher implements ClassFileTransformer {
    static final String TARGET = "zombie/gameStates/ConnectToServerState";
    static final String HOOK = "cookie/slicer/helper/JoinHooks";
    static volatile int hooked = -1; // -1 not loaded yet, 0 failed, 1 on
    static volatile String error = "";

    static List<ClassPatch.Redirect> plan() {
        List<ClassPatch.Redirect> rs = new ArrayList<>();
        rs.add(new ClassPatch.Redirect("WorkshopUpdate", "()V", ClassPatch.INVOKEVIRTUAL,
            "java/util/ArrayList", "size", "()I", null, 1, "items", "(Ljava/util/ArrayList;)I"));
        return rs;
    }

    static byte[] patch(byte[] bytes) {
        return new ClassPatch(bytes).apply(plan(), HOOK);
    }

    @Override
    public byte[] transform(ClassLoader loader, String className, Class<?> redefined,
                            ProtectionDomain pd, byte[] bytes) {
        if (!TARGET.equals(className) || redefined != null) return null;
        try {
            byte[] out = patch(bytes);
            hooked = 1;
            System.out.println("[CookieSlicerHelper] join: Workshop items together on");
            return out;
        } catch (Throwable t) {
            hooked = 0;
            error = String.valueOf(t.getMessage());
            System.out.println("[CookieSlicerHelper] join: Workshop items together off, the game keeps its own code: " + t.getMessage());
            return null;
        }
    }
}
