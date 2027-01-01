; The whole world on one map. Everything in tiles (4 studs), seen from the camera that looks at the hives: x goes right, z goes toward the
; hives, high is the height. The places of the fields fit the distances the macro really walks, within a few tiles.
global WORLD := Map(
    "Sunflower", [52, 46, 1], "Dandelion", [7.5, 56, 1], "Mushroom", [23.5, 29, 1], "Blue Flower", [-28, 22, 1], "Clover", [-43.5, 47, 8.5],
    "Strawberry", [42, -1, 5], "Spider", [14, 1, 5], "Bamboo", [-23, -6, 5], "Pineapple", [-65.5, -50, 17], "Stump", [-106, -43.5, 24],
    "Cactus", [48, -25, 17], "Pumpkin", [48.5, -45.5, 17], "Pine Tree", [79.5, -37.5, 17], "Rose", [80.5, 31, 5], "Mountain Top", [-19, -45, 44],
    "Coconut", [64, 115, 18], "Pepper", [121.5, 129, 31])
global HIVE_Z := 82, HIVE_X := 46.5, GLIDE := 18, SINK := 6.7      ; gliding goes 18 tiles a second and drops 6.7
global RecoverIn := "", WX := 0, WZ := 0, WorldKnown := false
; Standing in a field at x, y means standing there in the world
SetWorld(field, x, y) {
    global WX, WZ, WorldKnown
    if !WORLD.Has(field)
        return WorldKnown := false
    c := WORLD[field], a := FieldCam(field) * 0.785398
    WX := c[1] + x * Cos(a) + y * Sin(a), WZ := c[2] - x * Sin(a) + y * Cos(a), WorldKnown := true
}
; Every step on the way counts along
WorldStep(side, ahead) {
    global WX, WZ
    a := RouteCam * 0.785398
    WX += side * Cos(a) + ahead * Sin(a), WZ += ahead * Cos(a) - side * Sin(a)
}
HiveX(n) => HIVE_X - HIVE_GAP * (n - 1)
; In the air with the glider open and the camera toward the hives: fly to your hive. Straight first, then diagonally, so the sides come last.
FlyHome(high) {
    n := HiveSlot(), x := HiveX(n ? n : 3), z := HIVE_Z - 6, t0 := A_TickCount, air := Max(1, (high - 1.3) / SINK * 1000)
    Log("Flying to hive " (n ? n : "?") " from " Round(WX) ", " Round(WZ) " to " Round(x) ", " z)
    while (A_TickCount - t0 < air) {
        Guard(), dx := x - WX, dz := z - WZ
        if (dz < 2 && Abs(dx) < 3)
            break
        keys := Abs(dx) < 2 ? "w" : dz > Abs(dx) + 3 ? "w" : (dz < 2 ? "" : "w") (dx > 0 ? "d" : "a")
        if (keys != Dirs)
            Steer(keys)
        Track(GLIDE * 4), Sleep(8)
    }
    Steer("")
    Log("Down at about " Round(WX) ", " Round(WZ) " after " Round((A_TickCount - t0) / 1000, 1) " s")
}
