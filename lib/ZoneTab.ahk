; The zone pop-out: all zones as cards with a little picture. Click one and that's it. The pictures are drawn here, and a file in the pictures
; folder with the zone's name takes their place.
global ZTAB_H := 424
global Pick := {key: "Field", from: "Farm", cards: [], none: 0, back: 0}
global ZONE_COLOR := Map("Blue Flower", "Blue", "Bamboo", "Blue", "Pine Tree", "Blue", "Stump", "Blue", "Mushroom", "Red", "Strawberry", "Red", "Rose", "Red", "Pepper", "Red"
    , "Dandelion", "White", "Spider", "White", "Pineapple", "White", "Pumpkin", "White", "Coconut", "White", "Sunflower", "Mixed", "Clover", "Mixed", "Cactus", "Mixed", "Mountain Top", "Mixed")

BuildZoneTab() {
    for name in FIELDS
        b := AddBtn("", 0, 0, PickZone.Bind(name), "zone"), b.tab := "Pick", b.zone := name, Pick.cards.Push(b)
    Pick.none := AddBtn("None", 0, 0, PickZone.Bind("None"), "chip"), Pick.none.tab := "Pick"
    Pick.back := AddBtn("Back", 0, 0, () => OpenTab(Pick.from), "chip"), Pick.back.tab := "Pick"
}
OpenPicker(key) => (Pick.key := key, Pick.from := "Farm", OpenTab("Pick"))
PickZone(name) {
    if (name != "None" && !CanEnter(name))
        return Tell(name " needs " PLACES[name].bees " bees. You said you have " MyBees() ".")
    SlideTo(Pick.key, name), OpenTab(Pick.from)
}
; Trips there and back that worked, counted from real runs. Never guessed
CountTrip(field, good) {
    if (Fleeing || !PLACES.Has(field))
        return
    p1 := StrSplit(IniRead(INI, "TripRate", field, "0,0"), ",")
    IniWrite Integer(p1[1]) + (good ? 1 : 0) "," Integer(p1[2]) + 1, INI, "TripRate", field
}
TripRate(field) {
    static cache := Map(), at := Map()
    if (!at.Has(field) || A_TickCount - at[field] > 4000)
        at[field] := A_TickCount, cache[field] := IniRead(INI, "TripRate", field, "0,0")
    p1 := StrSplit(cache[field], ",")
    return Integer(p1[2]) ? p1[1] "/" p1[2] " trips" : ""
}
ZoneSig() {
    s1 := Pick.key S[Pick.key] MyBees() " " Looks(Pick.back) Looks(Pick.none)
    for b in Pick.cards
        s1 .= Looks(b) TripRate(b.zone)
    return s1
}
PaintZones(gfx, y, open) {
    a := 255 * open ** 2
    if (open < 0.05)
        return
    Write_(gfx, Map("Field", "Pick your zone", "Field2", "And after that?", "Field3", "And the third?")[Pick.key], 16, y, 220, 27, 15, 0x1F2A30, a, 0)
    if (Pick.key != "Field")
        PaintBtn(gfx, Pick.none, 224, y, 56, 25, 11, a)
    else
        Pick.none.w := 0
    PaintBtn(gfx, Pick.back, 288, y, 58, 25, 11, a)
    for b in Pick.cards {
        col := Mod(A_Index - 1, 3), row := (A_Index - 1) // 3, can := CanEnter(b.zone), on := S[Pick.key] = b.zone
        lift := 2 * b.hot.v - 3 * b.press.v + 1.5 * b.wob.v, x := 12 + col * 113, yy := y + 35 + row * 64, aa := can ? a : a * 0.5
        b.x := x, b.y := yy, b.w := 109, b.h := 58
        RoundBox(gfx, 0x5A4306, x + 1, yy + 4, 107, 57, 12, 60 * aa / 255)
        RoundBox(gfx, on ? 0xC9F58A : Mix(0xFFF9CF, 0xFFFFFF, b.hot.v), x, yy - lift, 109, 57, 12, aa)
        ZonePicture(gfx, b.zone, x + 4, yy + 5 - lift, 36, 47, aa)
        size := StrLen(b.zone) > 8 ? 11 : 12, two := InStr(b.zone, " ")
        if two {
            p1 := StrSplit(b.zone, " ")
            Write_(gfx, p1[1], x + 43, yy + 4 - lift, 66, 14, 12, 0x1F2A30, aa, 0), Write_(gfx, p1[2], x + 43, yy + 17 - lift, 66, 14, 12, 0x1F2A30, aa, 0)
        } else
            Write_(gfx, b.zone, x + 43, yy + 9 - lift, 66, 16, size, 0x1F2A30, aa, 0)
        need := PLACES[b.zone].bees, rate := TripRate(b.zone)
        Write_(gfx, need ? need " bees" : "open", x + 43, yy + 31 - lift, 66, 12, 10, can ? 0x7A6B12 : 0xC0392B, can ? aa : a, 0)
        Write_(gfx, rate, x + 43, yy + 42 - lift, 66, 12, 9, 0x4E8A14, aa, 0)
    }
    Write_(gfx, MyBees() ? MyBees() " bees" : "Tell me your bees in the You tab", 244, y + 35 + 5 * 64 + 16, 104, 14, MyBees() ? 11 : 9, 0x7A6B12, a)
}
ZonePicture(gfx, name, x, y, w, h, a) {
    if (pic := Picture(name))
        return DrawPicture(gfx, pic, x, y, w, h, a)
    mix := Map("Blue", [0x4D7BE8, 0x3F68D0], "Red", [0xE8655A, 0xD24E44], "White", [0xEDEFF2, 0xD5DAE2], "Mixed", [0xF2C94C, 0xDDB032])[ZONE_COLOR[name]]
    RoundBox(gfx, 0x3E8E3C, x, y, w, h, 9, a), keep := Clip(gfx, x + 1, y + 1, w - 2, h - 2)
    loop 24 {                           ; flowers in this zone's color
        fx := x + 4 + Mod(A_Index - 1, 5) * 7 + 3 * Mod((A_Index - 1) // 5, 2), fy := y + 5 + (A_Index - 1) // 5 * 10
        Gdip_FillEllipse(gfx, Brush(mix[Mod(A_Index, 2) + 1], 150 * a / 255), fx, fy, 5, 5)
    }
    Gdip_FillEllipse(gfx, Brush(0x1F5A26, 90 * a / 255), x + 6, y + h - 14, w - 12, 9)
    Emblem(gfx, name, x + w / 2, y + h / 2, 15, a), Unclip(gfx, keep)
}
; One simple drawing for every zone. Sizes are in parts of r
Emblem(gfx, name, x, y, r, a) {
    O := (cx, cy, rx, ry, rgb) => Gdip_FillEllipse(gfx, Brush(rgb, a), x + (cx - rx) * r, y + (cy - ry) * r, 2 * rx * r, 2 * ry * r)
    B := (x1, y1, w1, h1, rgb, round1 := 0.1) => RoundBox(gfx, rgb, x + x1 * r, y + y1 * r, w1 * r, h1 * r, round1 * r, a)
    G := (rgb, pts*) => Gdip_FillPolygon(gfx, Brush(rgb, a), Grow(pts, x, y, r))
    Petals(n, far, size, rgb, cx := 0, cy := 0) {
        loop n
            t1 := (A_Index - 1) * 6.2832 / n, O(cx + far * Cos(t1), cy + far * Sin(t1), size, size, rgb)
    }
    switch name {
        case "Sunflower": B(-0.08, 0.3, 0.16, 0.95, 0x2F7D32), Petals(10, 0.62, 0.27, 0xFFC928, 0, -0.2), O(0, -0.2, 0.46, 0.46, 0x6B3E1D)
        case "Dandelion": B(-0.06, 0.1, 0.12, 1.1, 0x4C8F3A), Petals(12, 0.55, 0.17, 0xFFFFFF, 0, -0.35), O(0, -0.35, 0.45, 0.45, 0xF4F6F8), O(0, -0.35, 0.16, 0.16, 0xC9B27A)
        case "Mushroom": B(-0.25, 0, 0.5, 0.95, 0xF3E6CF, 0.2), O(0, -0.15, 0.95, 0.62, 0xD8392F), B(-0.95, -0.1, 1.9, 0.25, 0xD8392F), O(-0.4, -0.35, 0.16, 0.14, 0xFFFFFF), O(0.3, -0.45, 0.19, 0.16, 0xFFFFFF), O(0.6, -0.1, 0.12, 0.1, 0xFFFFFF)
        case "Blue Flower": B(-0.07, 0.2, 0.14, 1, 0x2F7D32), Petals(5, 0.48, 0.4, 0x3F74F2, 0, -0.2), O(0, -0.2, 0.25, 0.25, 0xFFE066)
        case "Clover": B(-0.06, 0.1, 0.12, 1, 0x1F6B2B), Petals(4, 0.5, 0.44, 0x38B449, 0, -0.15), Petals(4, 0.5, 0.22, 0x6FD67A, 0, -0.15)
        case "Strawberry": G(0xE3342F, [-0.75, -0.45], [0.75, -0.45], [0.45, 0.45], [0, 1.05], [-0.45, 0.45]), O(-0.38, -0.3, 0.42, 0.4, 0xE3342F), O(0.38, -0.3, 0.42, 0.4, 0xE3342F), G(0x3FA34D, [-0.6, -0.75], [0, -0.35], [0.6, -0.75], [0.2, -0.85], [0, -1.15], [-0.2, -0.85])
            , O(-0.3, 0, 0.06, 0.09, 0xFFE08A), O(0.3, 0, 0.06, 0.09, 0xFFE08A), O(0, 0.35, 0.06, 0.09, 0xFFE08A), O(0, -0.15, 0.06, 0.09, 0xFFE08A)
        case "Spider":
            for side in [-1, 1]
                for leg in [-0.35, -0.05, 0.25, 0.5]
                    G(0x26222B, [0, leg], [side * 0.75, leg - 0.38], [side * 1.05, leg + 0.15], [side * 0.72, leg - 0.25], [0, leg + 0.1])
            O(0, 0.25, 0.55, 0.6, 0x39333F), O(0, -0.42, 0.36, 0.34, 0x39333F), O(-0.13, -0.47, 0.08, 0.1, 0xFF5252), O(0.13, -0.47, 0.08, 0.1, 0xFF5252)
        case "Bamboo":
            for p1 in [[-0.6, -0.9, 1.9], [-0.12, -1.15, 2.2], [0.36, -0.75, 1.8]] {
                B(p1[1], p1[2], 0.26, p1[3], 0x5DBB3F, 0.08)
                loop 3
                    B(p1[1] - 0.04, p1[2] + A_Index * 0.5, 0.34, 0.08, 0x3B8A28, 0.04)
            }
            G(0x3B8A28, [0.1, -0.9], [0.85, -1.15], [0.35, -0.65])
        case "Pineapple": O(0, 0.3, 0.62, 0.78, 0xF2B233), G(0xC98A1B, [-0.5, 0], [-0.4, -0.1], [0.5, 0.7], [0.4, 0.8]), G(0xC98A1B, [0.5, 0], [0.4, -0.1], [-0.5, 0.7], [-0.4, 0.8]), G(0x3FA34D, [-0.55, -1.05], [-0.15, -0.35], [-0.2, -1.2], [0, -0.4], [0.2, -1.2], [0.15, -0.35], [0.55, -1.05], [0.25, -0.25], [-0.25, -0.25])
        case "Stump": B(-0.75, -0.25, 1.5, 1.05, 0x7A4B25, 0.15), O(0, -0.25, 0.75, 0.36, 0xC68B55), O(0, -0.25, 0.5, 0.23, 0xA86F3E), O(0, -0.25, 0.27, 0.12, 0xC68B55)
        case "Cactus": B(-0.25, -1.05, 0.5, 2.1, 0x3FA34D, 0.25), B(-0.8, -0.35, 0.28, 0.7, 0x3FA34D, 0.14), B(-0.75, 0.1, 0.6, 0.26, 0x3FA34D, 0.12), B(0.52, -0.6, 0.28, 0.75, 0x3FA34D, 0.14), B(0.15, -0.1, 0.6, 0.26, 0x3FA34D, 0.12), B(-0.05, -0.9, 0.06, 1.8, 0x2C7A38, 0.03), O(0, -1.05, 0.15, 0.12, 0xFF7BAC)
        case "Pumpkin": O(-0.45, 0.2, 0.45, 0.62, 0xE8761A), O(0.45, 0.2, 0.45, 0.62, 0xE8761A), O(0, 0.2, 0.42, 0.68, 0xF68B2C), B(-0.1, -0.85, 0.22, 0.45, 0x3B7D2E, 0.06), G(0x3FA34D, [0.05, -0.6], [0.7, -0.85], [0.45, -0.4])
        case "Pine Tree": B(-0.13, 0.55, 0.26, 0.55, 0x7A4B25, 0.04), G(0x1F6B3A, [0, -0.45], [0.85, 0.65], [-0.85, 0.65]), G(0x27834A, [0, -0.85], [0.68, 0.15], [-0.68, 0.15]), G(0x2F9B59, [0, -1.2], [0.5, -0.35], [-0.5, -0.35])
        case "Rose": B(-0.07, 0.2, 0.14, 1, 0x2F7D32), G(0x3FA34D, [0, 0.75], [0.6, 0.4], [0.35, 0.8]), O(0, -0.25, 0.68, 0.62, 0xC7202F), O(-0.12, -0.3, 0.48, 0.42, 0xE2404D), O(0.05, -0.33, 0.28, 0.24, 0xB0182A), O(0.02, -0.35, 0.12, 0.1, 0xF0707A)
        case "Mountain Top": G(0x7C8592, [-1.1, 0.95], [-0.15, -1], [1.1, 0.95]), G(0x646D7A, [-0.15, -1], [1.1, 0.95], [0.15, 0.95]), G(0xFFFFFF, [-0.15, -1], [0.27, -0.35], [0.05, -0.42], [-0.12, -0.2], [-0.28, -0.42], [-0.47, -0.35])
        case "Coconut": O(0, 0.1, 0.85, 0.85, 0x6B4323), O(0, -0.02, 0.62, 0.6, 0xFFFFFF), O(0, 0.02, 0.46, 0.42, 0xE6F2F0)
        case "Pepper": G(0xE3342F, [-0.55, -0.5], [0.45, -0.55], [0.6, 0], [0.3, 0.65], [-0.35, 1.1], [-0.15, 0.5], [-0.45, 0.1]), O(-0.25, -0.35, 0.34, 0.32, 0xE3342F), O(0.25, -0.38, 0.34, 0.32, 0xE3342F), B(-0.08, -1.05, 0.18, 0.5, 0x3FA34D, 0.08), O(-0.25, -0.25, 0.08, 0.2, 0xFF8A80)
    }
}
Grow(pts, x, y, r) {
    out := []
    for p1 in pts
        out.Push([x + p1[1] * r, y + p1[2] * r])
    return out
}
