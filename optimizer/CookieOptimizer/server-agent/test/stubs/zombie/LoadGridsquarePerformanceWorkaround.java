package zombie;

import zombie.iso.IsoGridSquare;

public final class LoadGridsquarePerformanceWorkaround {
    public static int calls;
    public static void LoadGridsquare(IsoGridSquare square) { calls++; }
}
