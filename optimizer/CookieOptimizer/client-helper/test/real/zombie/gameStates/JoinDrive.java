package zombie.gameStates;

import java.lang.reflect.Constructor;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.function.ToIntFunction;

/**
 * TEST DRIVER for the game's real Workshop item class (ConnectToServerState$WorkshopItem,
 * which only the game itself can name, so it is reached by its class name). tick() is the
 * game's own loop from ConnectToServerState.WorkshopUpdate(), with the "how many items"
 * call given from outside: the list's own size (the game as it is) or the helper's hook.
 */
public final class JoinDrive {
    private static final Class<?> ITEM;
    private static final Constructor<?> NEW;
    private static final Method UPDATE;
    private static final Field STATE, ERROR, ID;

    static {
        try {
            ITEM = Class.forName("zombie.gameStates.ConnectToServerState$WorkshopItem");
            NEW = ITEM.getDeclaredConstructor(long.class, long.class);
            NEW.setAccessible(true);
            UPDATE = ITEM.getDeclaredMethod("update");
            UPDATE.setAccessible(true);
            STATE = ITEM.getDeclaredField("state");
            STATE.setAccessible(true);
            ERROR = ITEM.getDeclaredField("error");
            ERROR.setAccessible(true);
            ID = ITEM.getDeclaredField("id");
            ID.setAccessible(true);
        } catch (Exception e) {
            throw new ExceptionInInitializerError(e);
        }
    }

    private JoinDrive() {}

    public static Object item(long id, long serverTimeStamp) throws Exception {
        return NEW.newInstance(id, serverTimeStamp);
    }

    /** 1 = every item ready, -1 = an item failed (the game shows the error), 0 = still waiting */
    public static int tick(ArrayList<Object> items, ToIntFunction<ArrayList<?>> size) throws Exception {
        for (int i = 0; i < size.applyAsInt(items); i++) {
            Object item = items.get(i);
            UPDATE.invoke(item);
            String s = state(item);
            if ("Fail".equals(s)) return -1;
            if (!"Ready".equals(s)) return 0;
        }
        return 1;
    }

    public static String state(Object item) throws Exception { return ((Enum<?>) STATE.get(item)).name(); }

    public static String error(Object item) throws Exception { return (String) ERROR.get(item); }

    public static long id(Object item) throws Exception { return ID.getLong(item); }
}
