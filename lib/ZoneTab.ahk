; The zone pop-out: all zones as cards with a little picture. Click one and that's it. The pictures come out of your own game, and a file in
; the pictures folder with the zone's name takes their place.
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
ZoneSig() {
    s1 := Pick.key S[Pick.key] MyBees() " " Looks(Pick.back) Looks(Pick.none)
    for b in Pick.cards
        s1 .= Looks(b)
    return s1
}
PaintZones(gfx, y, open) {
    a := 255 * open ** 2
    if (open < 0.05)
        return
    if (Ui.tab = "Hive")
        return PaintHivePage(gfx, y, a)
    Write_(gfx, Map("Field", "Pick your zone", "Field2", "And after that?", "Field3", "And the third?")[Pick.key], 16, y, 220, 27, 15, 0x1F2A30, a, 0)
    if (Pick.key != "Field")
        PaintBtn(gfx, Pick.none, 224, y, 56, 25, 11, a)
    else
        Pick.none.w := 0
    PaintBtn(gfx, Pick.back, 288, y, 58, 25, 11, a)
    for b in Pick.cards {
        col := Mod(A_Index - 1, 3), row := (A_Index - 1) // 3, can := CanEnter(b.zone), on := S[Pick.key] = b.zone
        lift := Theme.flat ? 0 : 2 * b.hot.v - 3 * b.press.v + 1.5 * b.wob.v, x := 12 + col * 113, yy := y + 35 + row * 64, aa := can ? a : a * 0.5
        b.x := x, b.y := yy, b.w := 109, b.h := 58
        if !Theme.flat
            RoundBox(gfx, 0x5A4306, x + 1, yy + 4, 107, 57, 12, 60 * aa / 255)
        RoundBox(gfx, Lit(on ? 0xC9F58A : 0xFFF9CF, b.hot.v, on), x, yy - lift, 109, 57, 12, aa)
        ZonePicture(gfx, b.zone, x + 4, yy + 5 - lift, 36, 47, aa)
        size := StrLen(b.zone) > 8 ? 11 : 12, two := InStr(b.zone, " ")
        if two {
            p1 := StrSplit(b.zone, " ")
            Write_(gfx, p1[1], x + 43, yy + 4 - lift, 66, 14, 12, 0x1F2A30, aa, 0), Write_(gfx, p1[2], x + 43, yy + 17 - lift, 66, 14, 12, 0x1F2A30, aa, 0)
        } else
            Write_(gfx, b.zone, x + 43, yy + 9 - lift, 66, 16, size, 0x1F2A30, aa, 0)
        need := PLACES[b.zone].bees, rate :=
        Write_(gfx, need ? need " bees" : "open", x + 43, yy + 31 - lift, 66, 12, 10, can ? 0x7A6B12 : 0xC0392B, can ? aa : a, 0)
    }
    Write_(gfx, MyBees() ? MyBees() " bees" : "Tell me your bees in the You tab", 244, y + 35 + 5 * 64 + 16, 104, 14, MyBees() ? 11 : 9, 0x7A6B12, a)
}
; A small real picture of the zone out of your own game. No picture yet? Then just the color of its flowers, until you've been there once
ZonePicture(gfx, name, x, y, w, h, a) {
    static asked := Map()
    if (!asked.Has(name) && (asked[name] := true) && FileExist(was := "logs\above-" StrReplace(name, " ") ".jpg")) {
        try bmp := Gdip_CreateBitmapFromFile(was), ZoneShot(name, bmp), Gdip_DisposeImage(bmp)
    }
    if (pic := Picture(name))
        return DrawPicture(gfx, pic, x, y, w, h, a)
    RoundBox(gfx, Map("Blue", 0x6E93E6, "Red", 0xE0776D, "White", 0xDDE3E8, "Mixed", 0xE3C25A)[ZONE_COLOR[name]], x, y, w, h, 8, a * 0.6)
}
; Cuts the picture for a zone's card out of a screenshot: right of the bear, where the things are that stand around the zone
ZoneShot(name, bmp) {
    file := "pictures\from your game\" name ".png"
    if (bmp <= 0 || FileExist(file))
        return
    DirCreate "pictures\from your game"
    w0 := Gdip_GetImageWidth(bmp), h0 := Gdip_GetImageHeight(bmp), h := h0 * 0.61, w := h * 36 / 47, x := Min(w0 - w, w0 / 2 + h0 * 0.05)
    small := Gdip_CreateBitmap(108, 141), gfx := Gdip_GraphicsFromImage(small), Gdip_SetInterpolationMode(gfx, 7)
    Gdip_DrawImage(gfx, bmp, 0, 0, 108, 141, x, h0 * 0.11, w, h), Gdip_DeleteGraphics(gfx), Gdip_SaveBitmapToFile(small, file), Gdip_DisposeImage(small)
}
