package cookie.slicer;

import java.io.File;
import java.io.FileWriter;
import java.nio.file.Files;

import zombie.inventory.ItemContainer;

/**
 * v7 lazy loot (no game needed).
 *  T1  off (default): the game's own answer for every container, nothing counted
 *  T2  on: a container that is not filled yet is answered "filled", stays marked not explored, counted
 *  T3  on: a filled container is answered "filled", not counted
 *  T4  the setting: default false; lazy_loot=true in the file; changed while running = says "needs a restart"
 *  T5  the game class is only in the plan when asked for (start with lazy_loot=true, and the check command)
 */
public final class LootTest {
    static int fails;

    static void check(boolean ok, String what) {
        System.out.println((ok ? "  ok   " : "  FAIL ") + what);
        if (!ok) fails++;
    }

    public static void main(String[] a) throws Exception {
        ItemContainer fresh = new ItemContainer(), open = new ItemContainer();
        open.setExplored(true);
        Config.lazyLoot = false;
        long n0 = Hooks.lootLeft();
        check(!Hooks.lootExplored(fresh) && Hooks.lootExplored(open) && Hooks.lootLeft() == n0, "T1 off: the game's own answer, nothing counted");
        Config.lazyLoot = true;
        check(Hooks.lootExplored(fresh) && !fresh.isExplored() && Hooks.lootLeft() == n0 + 1, "T2 on: not filled yet -> left for the first opening, still marked not explored");
        check(Hooks.lootExplored(open) && Hooks.lootLeft() == n0 + 1, "T3 on: a filled container is not counted");
        Config.lazyLoot = false;

        File dir = Files.createTempDirectory("loot").toFile();
        Config.load(dir);
        check(!Config.lazyLoot && !Config.lazyLootAtStart && !Config.summary().contains("loot"), "T4 no file: off");
        File f = new File(dir, "CookieSlicer.properties");
        try (FileWriter w = new FileWriter(f)) { w.write("lazy_loot=true\n"); }
        Config.load(dir);
        check(Config.lazyLoot && Config.lazyLootAtStart && Config.summary().contains("first opened"), "T4 lazy_loot=true at start: on");
        try (FileWriter w = new FileWriter(f)) { w.write("lazy_loot=false\n# x\n"); }
        check(Config.reloadIfChanged() && !Config.lazyLoot && Config.lazyLootAtStart, "T4 switched off while running: off at once");
        Config.load(dir);
        try (FileWriter w = new FileWriter(f)) { w.write("lazy_loot=true\n# xy\n"); }
        check(!Config.lazyLootAtStart && Config.reloadIfChanged() && Config.lazyLoot && Config.summary().contains("needs a server restart"),
            "T4 switched on while running: says it needs a restart");
        Config.load(new File(dir, "none"));

        check(!new Patcher().classes().contains(Patcher.PICKER) && !new Patcher(false).classes().contains(Patcher.PICKER)
            && new Patcher(true).classes().contains(Patcher.PICKER), "T5 the loot class is only touched when asked for");
        System.out.println(fails == 0 ? "LootTest: all ok" : "LootTest: " + fails + " FAILED");
        System.exit(fails == 0 ? 0 : 1);
    }
}
