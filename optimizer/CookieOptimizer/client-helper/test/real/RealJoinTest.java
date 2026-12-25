package cookie.slicer.helper;

import java.util.ArrayList;
import java.util.function.ToIntFunction;
import zombie.core.znet.SteamWorkshop;
import zombie.core.znet.SteamWorkshopItem.ItemState;
import zombie.gameStates.JoinDrive;

/**
 * Workshop items together, on the game's REAL item code (ConnectToServerState$WorkshopItem,
 * its states, its Steam callbacks), with a stand-in for Steam (test/real/zombie/core/znet).
 * Each case runs twice: the game's own way and with the helper's hook, and both must end
 * the same (same items ready, same error on the same item, Steam asked once per item).
 *  R1  12 items (5 installed, 4 not subscribed, 3 out of date), Steam works on asked items at once
 *  R2  the same when Steam only ever works on one item at a time: not slower, same end
 *  R3  Steam refuses a download / a download fails / an item is not the server's version
 *  R4  40 items to fetch: never more than the limit asked ahead
 *  R5  switched off: exactly the game's own calls
 */
public final class RealJoinTest {
    static int fails;

    static void check(boolean ok, String what) {
        System.out.println((ok ? "  ok   " : "  FAIL ") + what);
        if (!ok) fails++;
    }

    static final long SUB = ItemState.Subscribed.getValue(), INST = ItemState.Installed.getValue(), NEED = ItemState.NeedsUpdate.getValue();

    static final class Run {
        long ms;
        int result;
        String states = "", error = "";
        long failedId;
        int subs, dls, maxAsked, maxCallbacks;
    }

    interface Setup { void items(SteamWorkshop s, ArrayList<Object> list) throws Exception; }

    static Run run(Setup setup, boolean hook, boolean together) throws Exception {
        SteamWorkshop s = SteamWorkshop.instance;
        s.clear();
        s.together = together;
        ArrayList<Object> list = new ArrayList<>();
        setup.items(s, list);
        JoinHooks.reset();
        ToIntFunction<ArrayList<?>> size = hook ? JoinHooks::items : ArrayList::size;
        Run r = new Run();
        long t0 = System.currentTimeMillis();
        while (true) {
            s.run();
            r.result = JoinDrive.tick(list, size);
            int asked = 0;
            for (SteamWorkshop.Item it : s.items.values()) if (it.subscribeAt >= 0 || it.downloadDone >= 0) asked++;
            r.maxAsked = Math.max(r.maxAsked, asked);
            if (r.result != 0) break;
            if (System.currentTimeMillis() - t0 > 60_000) { r.result = -99; break; }
            Thread.sleep(5);
        }
        r.ms = System.currentTimeMillis() - t0;
        StringBuilder sb = new StringBuilder();
        for (Object o : list) {
            String st = JoinDrive.state(o);
            if (r.result == -1 && "Fail".equals(st) && r.failedId == 0) { r.failedId = JoinDrive.id(o); r.error = JoinDrive.error(o); }
            if (r.result == 1) sb.append(st.charAt(0));
        }
        r.states = sb.toString();
        for (SteamWorkshop.Item it : s.items.values()) { r.subs += it.subscribeCalls; r.dls += it.downloadCalls; }
        r.maxCallbacks = s.maxCallbacks;
        return r;
    }

    static void mixed(SteamWorkshop s, ArrayList<Object> list) throws Exception {
        // kinds: i installed and current, n not subscribed, u subscribed but out of date
        String kinds = "iinuinuiniun";
        for (int k = 0; k < kinds.length(); k++) {
            long id = 1000 + k;
            char c = kinds.charAt(k);
            if (c == 'i') s.put(id, SUB | INST, 77, 77);
            else if (c == 'n') s.put(id, 0, 0, 77);
            else s.put(id, SUB | INST | NEED, 55, 77);
            list.add(JoinDrive.item(id, 77));
        }
    }

    public static void main(String[] a) throws Exception {
        JoinHooks.want = true;
        JoinHooks.aside = false;
        // ---------------------------------------------------------------- R1
        Run own = run(RealJoinTest::mixed, false, true);
        Run ours = run(RealJoinTest::mixed, true, true);
        check(own.result == 1 && ours.result == 1 && own.states.equals("RRRRRRRRRRRR") && ours.states.equals(own.states),
            "R1 every item ends ready both ways (" + ours.states + ")");
        check(own.subs == 4 && own.dls == 7 && ours.subs == own.subs && ours.dls == own.dls,
            "R1 Steam is asked the same: 4 subscribes, 7 downloads, once per item (ours " + ours.subs + ", " + ours.dls + ")");
        check(own.maxAsked == 1 && ours.maxAsked > 1 && ours.maxAsked <= JoinHooks.MAX_AHEAD + 1,
            "R1 the game's way: 1 item at Steam at a time; with the hook: " + ours.maxAsked + " (limit " + (JoinHooks.MAX_AHEAD + 1) + ")");
        check(ours.ms * 3 < own.ms, "R1 7 items to fetch, each a fixed wait at Steam: " + own.ms + " ms one by one, " + ours.ms + " ms together");
        // ---------------------------------------------------------------- R2
        Run own2 = run(RealJoinTest::mixed, false, false);
        Run ours2 = run(RealJoinTest::mixed, true, false);
        check(ours2.result == 1 && ours2.states.equals(own2.states) && ours2.subs == 4 && ours2.dls == 7,
            "R2 Steam working one item at a time: same end, same calls");
        check(ours2.ms <= own2.ms * 1.15, "R2 and not slower than the game's own way: " + own2.ms + " ms / " + ours2.ms + " ms");
        // ---------------------------------------------------------------- R3
        Setup refuse = (s, list) -> { mixed(s, list); s.items.get(1010L).failDownloadCall = true; };
        Run a1 = run(refuse, false, true), a2 = run(refuse, true, true);
        check(a1.result == -1 && a2.result == -1 && a1.failedId == 1010 && a2.failedId == 1010 && "DownloadItemFalse".equals(a2.error) && a1.error.equals(a2.error),
            "R3 Steam refuses a download: the game stops on the same item with the same error (" + a2.failedId + " " + a2.error + ")");
        Setup broken = (s, list) -> { mixed(s, list); s.items.get(1006L).failDownload = true; };
        a1 = run(broken, false, true); a2 = run(broken, true, true);
        check(a1.result == -1 && a2.result == -1 && a1.failedId == 1006 && a2.failedId == 1006 && "ItemNotDownloaded".equals(a2.error),
            "R3 a download fails: same item, same error (" + a2.failedId + " " + a2.error + ")");
        Setup version = (s, list) -> { mixed(s, list); s.items.get(1007L).stamp = 60; };
        a1 = run(version, false, true); a2 = run(version, true, true);
        check(a1.result == -1 && a2.result == -1 && a1.failedId == 1007 && a2.failedId == 1007 && "VersionMismatch".equals(a2.error),
            "R3 an installed item is not the server's version: same item, same error (" + a2.failedId + " " + a2.error + ")");
        // ---------------------------------------------------------------- R4
        Setup many = (s, list) -> {
            for (int k = 0; k < 40; k++) { s.put(2000 + k, k % 2 == 0 ? 0 : SUB | NEED, 0, 9); list.add(JoinDrive.item(2000 + k, 9)); }
        };
        SteamWorkshop.instance.latencyMs = 60;
        Run m1 = run(many, false, true), m2 = run(many, true, true);
        SteamWorkshop.instance.latencyMs = 150;
        check(m1.result == 1 && m2.result == 1 && m2.states.equals(m1.states) && m2.dls == 40 && m2.subs == 20,
            "R4 40 items to fetch (a new player): all ready, Steam asked once per item");
        check(m2.maxAsked <= JoinHooks.MAX_AHEAD + 1 && m2.maxCallbacks <= JoinHooks.MAX_AHEAD + 1,
            "R4 never more than " + (JoinHooks.MAX_AHEAD + 1) + " at Steam at once (most: " + m2.maxAsked + "); " + m1.ms + " ms one by one, " + m2.ms + " ms together");
        check(SteamWorkshop.instance.callbackCount() == 0, "R4 nothing of ours is left listening to Steam afterwards");
        // ---------------------------------------------------------------- R5
        JoinHooks.want = false;
        Run off = run(RealJoinTest::mixed, true, true);
        JoinHooks.want = true;
        check(off.result == 1 && off.maxAsked == 1 && off.subs == 4 && off.dls == 7, "R5 switched off: one item at a time, the game's own calls");
        System.out.println(fails == 0 ? "RealJoinTest: ALL OK" : "RealJoinTest: " + fails + " FAILED");
        if (fails > 0) System.exit(1);
    }
}
