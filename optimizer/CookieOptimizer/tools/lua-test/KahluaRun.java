import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

import se.krka.kahlua.j2se.J2SEPlatform;
import se.krka.kahlua.luaj.compiler.LuaCompiler;
import se.krka.kahlua.vm.JavaFunction;
import se.krka.kahlua.vm.KahluaTable;
import se.krka.kahlua.vm.KahluaThread;
import se.krka.kahlua.vm.LuaCallFrame;
import se.krka.kahlua.vm.LuaClosure;

/**
 * Runs the same Lua tests (prelude.lua + test_*.lua) on the game's own Lua (Kahlua, from
 * projectzomboid.jar) instead of plain Lua 5.1, and first compiles every Lua file of the mod
 * with the game's compiler. Run from a folder that holds the game's stdlib.lua.
 * Usage: KahluaRun <mod lua dir> <texts.lua> <prelude.lua> <test.lua>... ; --compile <file>...
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
public final class KahluaRun {
    static String read(String f) throws Exception {
        String s = new String(Files.readAllBytes(new File(f).toPath()), StandardCharsets.UTF_8);
        return s.startsWith("\uFEFF") ? s.substring(1) : s;
    }

    public static void main(String[] a) throws Exception {
        int fails = 0;
        if ("--compile".equals(a[0])) {
            J2SEPlatform p = new J2SEPlatform();
            KahluaTable env = p.newEnvironment();
            for (int i = 1; i < a.length; i++) {
                try {
                    LuaCompiler.loadstring(read(a[i]), new File(a[i]).getName(), env);
                } catch (Throwable t) {
                    fails++;
                    System.out.println("  FAIL K1 " + a[i] + ": " + t);
                }
            }
            System.out.println((fails == 0 ? "  ok   " : "  FAIL ") + "K1 the game's own Lua compiler accepts all " + (a.length - 1) + " Lua files of the mod");
            System.exit(fails == 0 ? 0 : 1);
        }
        int oks = 0;
        for (int i = 3; i < a.length; i++) {
            J2SEPlatform p = new J2SEPlatform();
            final KahluaTable env = p.newEnvironment();
            final KahluaThread th = new KahluaThread(p, env);
            th.debugOwnerThread = Thread.currentThread();
            env.rawset("MOD_LUA", a[0]);
            env.rawset("TEST_DIR", new File(a[2]).getAbsoluteFile().getParent());
            env.rawset("dofile", (JavaFunction) (LuaCallFrame f, int n) -> {
                String file = (String) f.get(0);
                try {
                    LuaClosure c = LuaCompiler.loadstring(read(file), new File(file).getName(), env);
                    th.call(c, null, null, null);
                } catch (RuntimeException e) {
                    throw e;
                } catch (Exception e) {
                    throw new RuntimeException(e);
                }
                return 0;
            });
            String name = new File(a[i]).getName();
            try {
                th.call(LuaCompiler.loadstring(read(a[1]), "texts.lua", env), null, null, null);
                th.call(LuaCompiler.loadstring(read(a[2]), "prelude.lua", env), null, null, null);
                th.call(LuaCompiler.loadstring(read(a[i]), name, env), null, null, null);
            } catch (Throwable t) {
                fails++;
                System.out.println("  FAIL " + name + " stopped: " + t);
            }
            Object f = env.rawget("T_FAILS"), o = env.rawget("T_OKS");
            fails += f instanceof Double ? ((Double) f).intValue() : 1;
            oks += o instanceof Double ? ((Double) o).intValue() : 0;
        }
        System.out.println(fails == 0 ? "ALL OK on the game's Lua (" + oks + " checks)" : fails + " FAILED on the game's Lua");
        System.exit(fails == 0 ? 0 : 1);
    }
}
