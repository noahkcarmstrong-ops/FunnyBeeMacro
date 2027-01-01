; The whole world on one map, with the exact spots from a full size copy of the island. Everything in tiles (4 studs), seen from the camera
; that looks at the hives: x goes right, z goes toward the hives, high is how high the flowers stand.
global WORLD := Map(
    "Sunflower", [53, 43.5, 0.9],
    "Dandelion", [8, 55, 0.9],
    "Mushroom", [23, 27.5, 0.9],
    "Blue Flower", [-36.5, 24.5, 0.9],
    "Clover", [-39, 48.5, 8.3],
    "Strawberry", [45, -3, 4.9],
    "Spider", [11, -4, 4.9],
    "Bamboo", [-32.5, -7, 4.9],
    "Pineapple", [-63.5, -52.5, 16.9],
    "Stump", [-105.5, -43.5, 23.9],
    "Cactus", [47.5, -26, 16.9],
    "Pumpkin", [47.5, -46.5, 16.9],
    "Pine Tree", [82.5, -47.5, 16.9],
    "Rose", [82.5, 32, 4.9],
    "Mountain Top", [-19, -42, 43.9],
    "Coconut", [64, 116.5, 17.7],
    "Pepper", [122.5, 133.5, 30.7])
global HIVE_Z := 87, HIVE_X := 46.6, GLIDE := 18, SINK := 6.7      ; gliding goes 18 tiles a second and drops 6.7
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
; The field we must be in or next to, going by our own steps
NearField(room := 14) {
    best := "", near := room
    for name, c in WORLD {
        place := PLACES[name], odd := Mod(FieldCam(name), 4) = 2, w := odd ? place.long : place.wide, l := odd ? place.wide : place.long
        d := Max(Abs(WX - c[1]) - w, Abs(WZ - c[2]) - l)
        if (d < near)
            near := d, best := name
    }
    return WorldKnown ? best : ""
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
