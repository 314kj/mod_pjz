package cookie.slicer.helper;

import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.ArrayList;

/**
 * Called by the game while it waits for the server's Workshop items (see JoinPatcher).
 * The game walks its list from the top and stops at the first item that is not ready, so
 * Steam is asked for one item, the game waits, then the next. Here the items after that
 * one are started as well, a few at a time, each with the game's own step (subscribe,
 * then download, then check): nothing is skipped and the game still checks every item in
 * its own order. Any surprise turns this off for the rest of the game and the game goes
 * on in its own way.
 * Copyright (c) AKA / Cookie Cheetah. All rights reserved.
 */
public final class JoinHooks {
    /** items after the game's own one that may be waiting on Steam at the same time */
    static final int MAX_AHEAD = 6;
    static final long EVERY_MS = 50;

    static volatile boolean want = true;   // join.txt next to the jar ("fast=0" = off)
    static volatile boolean aside;         // another optimizer changes the same code (Others)
    private static volatile boolean broken;
    private static long lastPump;
    private static Method update;
    private static Field state;
    static volatile int started;           // items started ahead in this game (for the pc file / tests)

    private JoinHooks() {}

    /** stands in for ArrayList.size() in ConnectToServerState.WorkshopUpdate() */
    public static int items(ArrayList<?> list) {
        if (want && !aside && !broken) {
            try {
                long now = System.currentTimeMillis();
                if (now - lastPump >= EVERY_MS || now < lastPump) {
                    lastPump = now;
                    pump(list);
                }
            } catch (Throwable t) {
                broken = true;
                System.out.println("[CookieSlicerHelper] join: Workshop items together off (the game goes on its own way): " + t);
            }
        }
        return list.size();
    }

    /**
     * States (the game's own names): CheckItemState = look at Steam and take the next step,
     * SubscribePending / DownloadPending = waiting for Steam, Ready, Fail.
     * The first item that is not ready is the game's own; the ones after it are ours to start.
     */
    static void pump(ArrayList<?> list) throws Exception {
        int n = list.size();
        int first = -1;
        for (int i = 0; i < n; i++) {
            String s = stateName(list.get(i));
            if ("Fail".equals(s)) return; // the game is about to show the error: leave it all alone
            if (!"Ready".equals(s)) { first = i; break; }
        }
        if (first < 0) return;
        int waiting = 0;
        for (int i = first + 1; i < n; i++) {
            Object item = list.get(i);
            String s = stateName(item);
            if ("Ready".equals(s) || "Fail".equals(s)) continue;
            if ("DownloadPending".equals(s)) { waiting++; continue; } // Steam tells the item itself when it is done
            if ("SubscribePending".equals(s)) {
                waiting++;
                step(item); // moves on once Steam has said "subscribed"
                continue;
            }
            // CheckItemState: an installed item turns ready here without waiting on Steam
            if (waiting >= MAX_AHEAD) break;
            step(item);
            String after = stateName(item);
            if ("SubscribePending".equals(after) || "DownloadPending".equals(after)) {
                waiting++;
                started++;
            }
        }
    }

    private static void step(Object item) throws Exception {
        if (update == null) {
            Method m = item.getClass().getDeclaredMethod("update");
            m.setAccessible(true);
            update = m;
        }
        update.invoke(item);
    }

    private static String stateName(Object item) throws Exception {
        if (state == null) {
            Field f = item.getClass().getDeclaredField("state");
            f.setAccessible(true);
            state = f;
        }
        Object s = state.get(item);
        return s == null ? "" : ((Enum<?>) s).name();
    }

    /** for tests */
    static void reset() {
        broken = false;
        lastPump = 0;
        update = null;
        state = null;
        started = 0;
    }
}
