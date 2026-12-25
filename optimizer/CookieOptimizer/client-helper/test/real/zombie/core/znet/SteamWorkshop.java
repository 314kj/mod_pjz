package zombie.core.znet;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.Map;

/**
 * TEST STAND-IN for the game's SteamWorkshop (the real one needs Steam running): a small
 * model of Steam that the game's real join code (ConnectToServerState$WorkshopItem) talks
 * to. Only what that code calls is here. Callbacks are passed on the same way the game
 * does it (by index, while a callback may take itself off the list).
 * Model: a subscribe is answered after subscribeMs; a download is finished latencyMs
 * after Steam starts on it. together=true: Steam works on every asked item at once;
 * false: one after another, in the order asked.
 */
public class SteamWorkshop implements ISteamWorkshopCallback {
    public static final SteamWorkshop instance = new SteamWorkshop();

    public static final class Item {
        public long state;          // SteamWorkshopItem.ItemState bits
        public long stamp;          // install time stamp (0 = not installed)
        public long stampAfter;     // install time stamp once downloaded
        public long subscribeAt = -1, downloadAsked = -1, downloadDone = -1;
        public boolean failDownloadCall, failDownload;
        public int subscribeCalls, downloadCalls;
    }

    public final Map<Long, Item> items = new HashMap<>();
    private final ArrayList<ISteamWorkshopCallback> callbacks = new ArrayList<>();
    public long subscribeMs = 20, latencyMs = 150;
    public boolean together = true;
    private long busyUntil;
    public int maxCallbacks;

    public void clear() { items.clear(); callbacks.clear(); busyUntil = 0; maxCallbacks = 0; }

    public Item put(long id, long state, long stamp, long stampAfter) {
        Item it = new Item();
        it.state = state; it.stamp = stamp; it.stampAfter = stampAfter;
        items.put(id, it);
        return it;
    }

    /** Steam's own loop: answers what is due */
    public void run() {
        long now = System.currentTimeMillis();
        for (Map.Entry<Long, Item> e : new ArrayList<>(items.entrySet())) {
            Item it = e.getValue();
            if (it.subscribeAt >= 0 && now >= it.subscribeAt) {
                it.subscribeAt = -1;
                it.state = SteamWorkshopItem.ItemState.Subscribed.getValue() | SteamWorkshopItem.ItemState.NeedsUpdate.getValue();
                onItemSubscribed(e.getKey());
            }
            if (it.downloadDone >= 0 && now >= it.downloadDone) {
                it.downloadDone = -1;
                if (it.failDownload) { onItemNotDownloaded(e.getKey(), 2); continue; }
                it.state = SteamWorkshopItem.ItemState.Subscribed.getValue() | SteamWorkshopItem.ItemState.Installed.getValue();
                it.stamp = it.stampAfter;
                onItemDownloaded(e.getKey());
            }
        }
    }

    private void add(ISteamWorkshopCallback cb) {
        if (!callbacks.contains(cb)) callbacks.add(cb);
        maxCallbacks = Math.max(maxCallbacks, callbacks.size());
    }

    public long GetItemState(long id) { Item it = items.get(id); return it == null ? 0 : it.state; }

    public long GetItemInstallTimeStamp(long id) { Item it = items.get(id); return it == null ? 0 : it.stamp; }

    public boolean SubscribeItem(long id, ISteamWorkshopCallback cb) {
        add(cb);
        Item it = items.get(id);
        it.subscribeCalls++;
        it.subscribeAt = System.currentTimeMillis() + subscribeMs;
        return true;
    }

    public boolean DownloadItem(long id, boolean high, ISteamWorkshopCallback cb) {
        add(cb);
        Item it = items.get(id);
        it.downloadCalls++;
        if (it.failDownloadCall) return false;
        long now = System.currentTimeMillis();
        if (it.downloadAsked < 0) {
            it.downloadAsked = now;
            long start = together ? now : Math.max(now, busyUntil);
            it.downloadDone = start + latencyMs;
            busyUntil = it.downloadDone;
        }
        return true;
    }

    /** false = "no numbers yet": the game then skips its progress message to the Lua screen (no Lua in the test) */
    public boolean GetItemDownloadInfo(long id, long[] out) { return false; }

    public void RemoveCallback(ISteamWorkshopCallback cb) { callbacks.remove(cb); }

    public int callbackCount() { return callbacks.size(); }

    @Override public void onItemCreated(long id, boolean b) {}
    @Override public void onItemNotCreated(int r) {}
    @Override public void onItemUpdated(boolean b) {}
    @Override public void onItemNotUpdated(int r) {}
    @Override public void onItemSubscribed(long id) { for (int i = 0; i < callbacks.size(); i++) callbacks.get(i).onItemSubscribed(id); }
    @Override public void onItemNotSubscribed(long id, int r) { for (int i = 0; i < callbacks.size(); i++) callbacks.get(i).onItemNotSubscribed(id, r); }
    @Override public void onItemDownloaded(long id) { for (int i = 0; i < callbacks.size(); i++) callbacks.get(i).onItemDownloaded(id); }
    @Override public void onItemNotDownloaded(long id, int r) { for (int i = 0; i < callbacks.size(); i++) callbacks.get(i).onItemNotDownloaded(id, r); }
    @Override public void onItemQueryCompleted(long h, int n) {}
    @Override public void onItemQueryNotCompleted(long h, int r) {}
}
