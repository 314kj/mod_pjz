import java.lang.reflect.Field;
import java.lang.reflect.Method;

/**
 * v7 lazy loot against the game's real classes (the game's Java 25; class path: the patched
 * LoadGridsquarePerformanceWorkaround$ItemPicker, the agent's classes, an unsigned copy of the game jar).
 *  L1  the patched class passes Java's bytecode check
 *  L2  lazy on: the game's real checkObject leaves a not-yet-filled container alone (empty, still
 *      "not explored", counted) and does not enter the loot roll
 *  L3  lazy off: the same call goes into the game's own loot roll (the container ends up marked
 *      explored, or the roll stops for want of a loaded world - either way the game's path ran)
 *  L4  a container that is filled already is never counted
 * Objects are made without their constructors (no world, no textures).
 */
public final class RealLootTest {
    static int fails;

    static void check(boolean ok, String what) {
        System.out.println((ok ? "  ok   " : "  FAIL ") + what);
        if (!ok) fails++;
    }

    static Field field(Class<?> k, String name) throws Exception {
        for (Class<?> c = k; c != null; c = c.getSuperclass()) {
            try {
                Field f = c.getDeclaredField(name);
                f.setAccessible(true);
                return f;
            } catch (NoSuchFieldException ignored) { }
        }
        throw new NoSuchFieldException(k.getName() + "." + name);
    }

    public static void main(String[] a) throws Exception {
        System.out.println("lazy loot on the game's classes, Java " + System.getProperty("java.version"));
        Class<?> picker = Class.forName("zombie.LoadGridsquarePerformanceWorkaround$ItemPicker");
        check(true, "L1 the patched class passes Java's bytecode check");
        Field uf = Class.forName("sun.misc.Unsafe").getDeclaredField("theUnsafe");
        uf.setAccessible(true);
        Object unsafe = uf.get(null);
        Method alloc = unsafe.getClass().getMethod("allocateInstance", Class.class);
        Class<?> objK = Class.forName("zombie.iso.IsoObject"), sprK = Class.forName("zombie.iso.sprite.IsoSprite"),
            conK = Class.forName("zombie.inventory.ItemContainer"), cfg = Class.forName("cookie.slicer.Config"),
            hooks = Class.forName("cookie.slicer.Hooks");
        Object sprite = alloc.invoke(unsafe, sprK);
        field(sprK, "name").set(sprite, "location_shop_generic_01_40");
        Object obj = alloc.invoke(unsafe, objK);
        field(objK, "sprite").set(obj, sprite);
        Object con = conK.getConstructor().newInstance();
        field(objK, "container").set(obj, con);
        Object inst = field(picker, "instance").get(null);
        Method checkObject = picker.getMethod("checkObject", objK);
        checkObject.setAccessible(true); // the game's class is not public
        Method explored = conK.getMethod("isExplored"), empty = conK.getMethod("isEmpty");
        Field lazy = field(cfg, "lazyLoot");
        Method left = hooks.getDeclaredMethod("lootLeft");
        left.setAccessible(true);

        lazy.setBoolean(null, true);
        long n0 = (Long) left.invoke(null);
        Throwable t = null;
        try { checkObject.invoke(inst, obj); } catch (Throwable e) { t = e.getCause() == null ? e : e.getCause(); }
        check(t == null && !(Boolean) explored.invoke(con) && (Boolean) empty.invoke(con) && (Long) left.invoke(null) == n0 + 1,
            "L2 lazy on: container left alone (empty, not explored, counted)" + (t == null ? "" : ": " + t));

        lazy.setBoolean(null, false);
        t = null;
        try { checkObject.invoke(inst, obj); } catch (Throwable e) { t = e.getCause() == null ? e : e.getCause(); }
        boolean inRoll = false;
        if (t != null) for (StackTraceElement e : t.getStackTrace()) if (e.getClassName().startsWith("zombie.inventory.ItemPick")) inRoll = true;
        boolean rolled = inRoll || (t == null && (Boolean) explored.invoke(con));
        check(rolled && (Long) left.invoke(null) == n0 + 1, "L3 lazy off: the game's own loot roll ran ("
            + (t != null ? "stopped inside it without a world: " + t.getClass().getSimpleName() : "container now explored") + ")");

        lazy.setBoolean(null, true);
        conK.getMethod("setExplored", boolean.class).invoke(con, true);
        t = null;
        try { checkObject.invoke(inst, obj); } catch (Throwable e) { t = e.getCause() == null ? e : e.getCause(); }
        check((Long) left.invoke(null) == n0 + 1, "L4 a filled container is not counted" + (t == null ? "" : " (" + t.getClass().getSimpleName() + " in the overlay step without a world)"));
        System.out.println(fails == 0 ? "RealLootTest: all ok" : "RealLootTest: " + fails + " FAILED");
        System.exit(fails == 0 ? 0 : 1);
    }
}
