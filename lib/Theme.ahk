; Themes. The menu is written in the colors of Funny Bee, and every other theme says what each of those colors becomes.
global THEMES := ["Liquid Glass", "Black", "White"]       ; the yellow one is off for now. Put "Funny Bee" in here and it's back
global Theme := {name: "Funny Bee", flat: false, glass: false, map: Map()}
; what it is:            background  title     ink       soft ink  softer    box       box lit   row lit   accent    accent lip  accent ink  tab off   tab off ink  card      card on   message
global THEME_COLORS := Map(
    "Black", {c: [0x141619, 0x1C1F23, 0xECEEF1, 0xA3A9B2, 0x868D97, 0x272B31, 0x343941, 0x22262B, 0x4A515C, 0x363B44, 0xFAFBFC, 0x23272C, 0xB9BFC8, 0x1F2327, 0x2C5B3A, 0x1C1F23], title: 0xF4F5F7},
    "White", {c: [0xF3F4F6, 0xFDFDFE, 0x1B1F24, 0x59616C, 0x737B87, 0xE3E6EB, 0xD6DAE1, 0xEAECF0, 0x2E343D, 0x1E232A, 0xFBFCFD, 0xE1E4E9, 0x3A414B, 0xFCFCFD, 0xC4EBCB, 0xFEFEFF], title: 0x1B1F24})
ApplyTheme(name := "") {
    global Theme
    S["Theme"] := name := THEMES[IndexOf(THEMES, name)]       ; one that is gone becomes the first
    if (name = "Funny Bee")
        Theme := {name: name, flat: false, glass: false, map: Map()}
    else if (name = "Liquid Glass")
        Theme := GlassTheme()
    else {
        d := THEME_COLORS[name], c := d.c, dark := name = "Black"
        Theme := {name: name, flat: true, glass: false, title: d.title, head: c[2], line: dark ? 0x2B2F35 : 0xDADDE3, offInk: c[13], map: Map(
            0xEFDC4A, c[1], 0x1F2A30, c[3], 0x7A4A00, c[3], 0x7A6B12, c[4], 0x6B5E10, c[4], 0x8A7A1C, c[5], 0x5A4A0C, c[4]
            , 0xCDBB36, c[6], 0xDCCB4C, c[7], 0xFFFBC8, c[8], 0xFF9D14, c[9], 0xB07515, c[10], 0xFFC04D, c[9], 0x3B2300, c[11]
            , 0xF7E98A, c[12], 0xC9B43A, c[12], 0xFFF9CF, c[14], 0xF1F4F6, c[14], 0xC9F58A, c[15], 0xFFF048, c[16], 0x8A5A08, c[10]
            , 0x7BDD25, 0x3FA864, 0x4E9414, 0x2F8450, 0x0F3300, 0xFAFEFB, 0xE8503C, 0xD0524A, 0x97291B, 0xA53D37, 0x9C2A1B, 0xA53D37, 0x3A0E0A, 0xFEFAFA
            , 0xFC4B3C, c[9], 0xA92E24, c[10], 0xCFFF6A, 0x6FD494, 0x5A4306, 0x0A1016, 0xB05A00, dark ? 0xF0A35A : 0x9A4B00
            , 0x7DC852, dark ? 0x3B7F4B : 0x7FD081, 0x58C322, dark ? 0x45985A : 0x6AC76E, 0xE08474, dark ? 0x7A3D38 : 0xE99A8D, 0xD9DDE0, dark ? 0x30353C : 0xCBD3DA
            , 0xA9B0A4, dark ? 0x3A3F46 : 0xB3BAC2, 0xC9C3B8, dark ? 0x2D3137 : 0xD3D7DC, 0x6F7B84, c[5], 0x3F8F12, dark ? 0x7ED492 : 0x2C7A3F
            , 0xB0452F, dark ? 0xF09080 : 0xB0402F, 0xC0392B, dark ? 0xF09080 : 0xBB382B, 0x8A2F1E, dark ? 0xF5B0A4 : 0x82301F)}
    }
    if (IsSet(Menu1) && Menu1)
        GlassWindow(Theme.glass), ShapeMenu()
    if (IsSet(Hud) && Hud)
        ThemeHud()
}
T_(rgb) => Theme.map.Has(rgb) ? Theme.map[rgb] : rgb
; A card you point at. In the plain themes it only gets a touch lighter, or darker on white, so the words stay easy to read
Lit(rgb, hot, on := false) => Theme.flat ? Mix(rgb, Theme.name = "White" ? 0x000000 : 0xFFFFFF, (Theme.name = "White" ? 0.05 : 0.09) * hot) : on ? rgb : Mix(rgb, 0xFFFFFF, hot)
; The plain themes don't bounce, slide or squash. Things are where they belong at once and fade in, that's all
Calm(sp, to) {
    if Theme.flat
        sp.v := to, sp.s := 0
    sp.to := to
}
; The box over the game gets the same colors
ThemeHud() {
    Hex := (rgb) => Format("{:06X}", Solid(T_(rgb)))
    Hud.BackColor := Hex(0xEFDC4A)
    H.title.Opt("Background" (Theme.flat ? Format("{:06X}", Theme.head) : "FFF940")), H.title.SetFont("c" (Theme.flat ? Format("{:06X}", Theme.title) : "1F2A30"))
    H.back.Opt("Background" (Theme.flat ? Hex(0xCDBB36) : "A08412")), H.bar.Opt("Background" (Theme.flat ? Hex(0x7BDD25) : "FF9D14"))
    for ctrl in [H.status, H.info, H.boost, H.plan*]
        ctrl.SetFont("c" Hex(0x1F2A30))
    try WinRedraw(Hud)
}
; The title bar without honey and without the bee: a calm strip with the name on the left
FlatTitle(gfx) {
    if !Theme.glass
        Gdip_FillRectangle(gfx, Brush(Theme.head), 0, 0, Ui.w + 2, 46), Gdip_FillRectangle(gfx, Brush(Theme.line), 0, 45.5, Ui.w + 2, 1)
    Write_(gfx, "Funny Bee Macro", 18, 0, 210, 46, 17, Theme.title, 255, 0)
    PaintBtn(gfx, Ui.min, 279, 9, 28, 28, 14, 255), PaintBtn(gfx, Ui.close, 314, 9, 28, 28, 14, 255)
}
; ---------------------------------------------------------------- Liquid Glass
; Windows blurs what's behind the menu, and everything on it is clear glass: a bright edge where the light hits, a shine on top, and a drop
; that flows to the tab you click. Here a color may have how solid it is in front: 0x30FFFFFF is a very clear white.
GlassTheme() => {name: "Liquid Glass", flat: true, glass: true, title: 0xFFFFFF, head: 0x232C3A, line: 0x232C3A, offInk: 0xE6ECF4, map: Map(
    0xEFDC4A, 0x1B2330, 0x1F2A30, 0xFFFFFF, 0x7A4A00, 0xFFFFFF, 0x7A6B12, 0xFFFFFF, 0x6B5E10, 0xFFFFFF, 0x8A7A1C, 0xFFFFFF, 0x5A4A0C, 0xFFFFFF
    , 0xCDBB36, 0x24FFFFFF, 0xDCCB4C, 0x3CFFFFFF, 0xFFFBC8, 0x1AFFFFFF, 0xFF9D14, 0x30FFFFFF, 0xB07515, 0x20FFFFFF, 0xFFC04D, 0x60FFFFFF, 0x3B2300, 0xFFFFFF
    , 0xF7E98A, 0x12FFFFFF, 0xC9B43A, 0x12FFFFFF, 0xFFF9CF, 0x18FFFFFF, 0xF1F4F6, 0x18FFFFFF, 0xC9F58A, 0x5A1FA844, 0xFFF048, 0x1D2634, 0x8A5A08, 0x4B5A70
    , 0x7BDD25, 0x6024C456, 0x4E9414, 0x8030D158, 0x0F3300, 0xFFFFFF, 0xE8503C, 0x66FF4A38, 0x97291B, 0x80FF453A, 0x9C2A1B, 0x80FF453A, 0x3A0E0A, 0xFFFFFF
    , 0xFC4B3C, 0x3EFFFFFF, 0xA92E24, 0x20FFFFFF, 0xCFFF6A, 0x6FD494, 0x5A4306, 0x0A1016, 0xB05A00, 0xFFC46B
    , 0x7DC852, 0xB01E9E43, 0x58C322, 0xD030D158, 0xE08474, 0x26FFFFFF, 0xD9DDE0, 0x30FFFFFF, 0xA9B0A4, 0x50FFFFFF, 0xC9C3B8, 0x18FFFFFF
    , 0x6F7B84, 0xFFFFFF, 0x3F8F12, 0x9DF5B4, 0xB0452F, 0xFFB3A8, 0xC0392B, 0xFFB3A8, 0x8A2F1E, 0xFFCFC8)}
; The same color without seeing through it, for the box over the game
Solid(c) {
    if !(k := c >> 24 & 255)
        return c
    out := 0
    for sh in [16, 8, 0]
        out |= Round((0x1B2330 >> sh & 255) * (1 - k / 255) + (c >> sh & 255) * k / 255) << sh
    return out
}
; The glass is a picture that's see-through dot by dot, so its edge can be round and smooth. Windows' blur always has its own small corners, so
; that sits in a second, slightly smaller window right behind it, where its corners don't stick out. No blur on this PC? Then a dark background
GlassWindow(on) {
    static was := false
    if (on = was)
        return
    was := on, Ui.clear := false
    try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", Menu1.Hwnd, "int", 33, "int*", on ? 1 : 2, "int", 4)
    if !on {
        WinSetExStyle "-0x80000", Menu1
        if Ui.back
            Ui.back.Destroy(), Ui.back := 0
        return
    }
    WinSetTransparent "Off", Menu1
    WinSetExStyle "+0x80000", Menu1
    Ui.back := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000020 -DPIScale", "Funny Bee glass"), Ui.back.BackColor := "000000"
    try {
        DllCall("dwmapi\DwmSetWindowAttribute", "ptr", Ui.back.Hwnd, "int", 33, "int*", 2, "int", 4)
        NumPut("int", 3, "int", 0, "uint", 0, "int", 0, how := Buffer(16)), NumPut("int", 19, "int", 0, "ptr", how.Ptr, "uptr", 16, ask := Buffer(24, 0))
        Ui.clear := DllCall("user32\SetWindowCompositionAttribute", "ptr", Ui.back.Hwnd, "ptr", ask) != 0
    }
    Log("Liquid Glass on Windows " A_OSVersion ": " (Ui.clear ? "Windows blurs the background" : "no blur on this PC, so a dark background"))
    StreamCheck()
}
; Keeps the blur right behind the glass, wherever that goes
BackFollow(*) {
    static last := ""
    if (!Ui.back || !Ui.clear)
        return
    if (WinGetMinMax(Menu1) = -1 || !DllCall("IsWindowVisible", "ptr", Menu1.Hwnd)) {
        if (last != "")
            Ui.back.Hide(), last := ""
        return
    }
    Menu1.GetPos(&x, &y, &w, &h), in1 := P(GLASS_IN + (VerCompare(A_OSVersion, "10.0.22000") >= 0 ? 4 : 7)), now := x " " y " " w " " h
    if (now = last && DllCall("GetWindow", "ptr", Menu1.Hwnd, "uint", 2, "ptr") = Ui.back.Hwnd)
        return
    last := now         ; behind the menu, without taking the keyboard: 0x50 = show it, don't activate
    DllCall("SetWindowPos", "ptr", Ui.back.Hwnd, "ptr", Menu1.Hwnd, "int", x + in1, "int", y + in1, "int", w - 2 * in1, "int", h - 2 * in1, "uint", 0x50)
}
; The picture of the glass with its see-through parts
GlassBlit() {
    size := Buffer(8), NumPut("int", P(Ui.w), "int", P(Ui.h.v), size), from := Buffer(8, 0)
    DllCall("UpdateLayeredWindow", "ptr", Menu1.Hwnd, "ptr", 0, "ptr", 0, "ptr", size, "ptr", Ui.mdc, "ptr", from, "uint", 0, "uint*", 0x01FF0000, "uint", 2)
}
; A gradient from top to bottom, or from corner to corner. Colors with how solid in front
GlassFill(x, y, w, h, c1, c2, mode := 1) {
    rect := Buffer(16), NumPut("float", x - 1, "float", y - 1, "float", w + 2, "float", h + 2, rect)
    DllCall("gdiplus\GdipCreateLineBrushFromRect", "ptr", rect, "uint", c1, "uint", c2, "int", mode, "int", 3, "ptr*", &b := 0)
    return b
}
RoundPath(x, y, w, h, r) {
    path := Gdip_CreatePath(), d := Max(1, 2 * Min(r, w / 2, h / 2))
    for a in [[x, y, 180], [x + w - d, y, 270], [x + w - d, y + h - d, 0], [x, y + h - d, 90]]
        DllCall("gdiplus\GdipAddPathArc", "ptr", path, "float", a[1], "float", a[2], "float", d, "float", d, "float", a[3], "float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "ptr", path)
    return path
}
; The bright edge: strongest at the top left, gone in the middle, and a little back at the bottom right
GlassEdge(gfx, x, y, w, h, r, a, wide := 1) {
    for part in [[0xFFFFFF, 205, 10, x, y, 2], [0xFFFFFF, 0, 95, x + w * 0.35, y + h * 0.35, 2]] {
        b := GlassFill(x, y, w, h, Round(part[2] * a) << 24 | part[1], Round(part[3] * a) << 24 | part[1], 2), path := RoundPath(x, y, w, h, r)
        DllCall("gdiplus\GdipCreatePen2", "ptr", b, "float", wide, "int", 2, "ptr*", &pen := 0)
        DllCall("gdiplus\GdipDrawPath", "ptr", gfx, "ptr", pen, "ptr", path)
        Gdip_DeletePen(pen), Gdip_DeletePath(path), Gdip_DeleteBrush(b)
    }
}
; A piece of glass. c: its color with how solid it is
GlassBox(gfx, c, x, y, w, h, r, alpha) {
    k := (c >> 24 & 255) * alpha / 255, rgb := c & 0xFFFFFF, r := Min(r * 1.3, h / 2)
    b := GlassFill(x, y, w, h, Round(Min(255, k * 1.3)) << 24 | rgb, Round(k * 0.75) << 24 | rgb), path := RoundPath(x, y, w, h, r)
    Gdip_FillPath(gfx, b, path), Gdip_DeleteBrush(b), Gdip_DeletePath(path)
    if (h < 20 || w < 24)
        return
    b := GlassFill(x, y, w, h * 0.5, Round(26 * alpha / 255) << 24 | 0xFFFFFF, 0xFFFFFF), path := RoundPath(x + 1.5, y + 1.2, w - 3, h * 0.46, Min(r, h * 0.23))     ; the shine
    Gdip_FillPath(gfx, b, path), Gdip_DeleteBrush(b), Gdip_DeletePath(path)
    GlassEdge(gfx, x + 0.5, y + 0.5, w - 1, h - 1, r, alpha / 255 * 0.8)
}
; The sheet all of it lies on
GlassBack(gfx, w, h) {
    Gdip_GraphicsClear(gfx, 0), e := GLASS_IN, path := RoundPath(e, e, w - 2 * e, h - 2 * e, GLASS_R)

    b := Ui.clear ? Gdip_BrushCreateSolid(0x5A2C3B54) : GlassFill(0, 0, w, h, 0xFF4A6E96, 0xFF54457A, 2), Gdip_FillPath(gfx, b, path), Gdip_DeleteBrush(b)
    b := GlassFill(0, 0, w, 150, 0x22FFFFFF, 0x00FFFFFF), keep := Clip(gfx, 0, 0, w, 149), Gdip_FillPath(gfx, b, path), Unclip(gfx, keep), Gdip_DeleteBrush(b), Gdip_DeletePath(path)
}
; The window itself can only be cut out roughly. So the glass ends a little before that, with a smooth edge, and the rough one has nothing on it
global GLASS_IN := 2, GLASS_R := 24
; The thick edge of the sheet, where glass bends the light: soft bands inside, a hint of color, and a sharp bright line
GlassRim(gfx, w, h) {
    Ring(far, wide, color) {
        far += GLASS_IN, path := RoundPath(far, far, w - 2 * far, h - 2 * far, Max(2, GLASS_R + GLASS_IN - far)), pen := Gdip_CreatePen(color, wide)
        Gdip_DrawPath(gfx, pen, path), Gdip_DeletePen(pen), Gdip_DeletePath(path)
    }
    Ring(4.5, 9, 0x09FFFFFF), Ring(2.5, 5, 0x0DFFFFFF), Ring(1.25, 2.5, 0x16FFFFFF), Ring(1.6, 1, 0x3A6FD8FF), Ring(2.6, 1, 0x30FF9CCB)
    GlassEdge(gfx, GLASS_IN + 0.7, GLASS_IN + 0.7, w - 2 * GLASS_IN - 1.4, h - 2 * GLASS_IN - 1.4, GLASS_R - 0.7, 1, 1.4)
}
; The x and the minus are drawn, a letter is never exactly in the middle
Cross(gfx, what, cx, cy, ink, a) {
    for line in what = "×" ? [[-4, -4, 4, 4], [-4, 4, 4, -4]] : [[-4.5, 0, 4.5, 0]] {
        pen := Gdip_CreatePen(Round(a) << 24 | T_(ink) & 0xFFFFFF, 2), DllCall("gdiplus\GdipSetPenLineCap197819", "ptr", pen, "int", 2, "int", 2, "int", 2)
        DllCall("gdiplus\GdipDrawLine", "ptr", gfx, "ptr", pen, "float", cx + line[1], "float", cy + line[2], "float", cx + line[3], "float", cy + line[4]), Gdip_DeletePen(pen)
    }
}
; The tabs: one long piece of glass, and a drop that flows to the one you click and stretches on the way
GlassTabs(gfx, open) {
    a := 255 * open ** 2, y := 66
    GlassBox(gfx, 0x16FFFFFF, 10, y - 3, 340, 32, 16, a)
    far := Min(26, Abs(Ui.drop.s) * 0.045), x := Ui.drop.v - far / 2, w := 53 + far, h := 27 - far * 0.22
    GlassBox(gfx, 0x58FFFFFF, x, y + 13 - h / 2, w, h, 14, a)
    for b in Ui.tabBtns
        b.x := 13 + (A_Index - 1) * 56.2, b.y := y, b.w := 53, b.h := 26, Write_(gfx, b.text, b.x, y, 53, 26, 12, 0x1F2A30, a * (b.face = 0xFF9D14 ? 1 : 0.78 + 0.22 * b.hot.v))
}
; A button: it gets lighter when you point at it, gives in when you press it, and wobbles a little when you let go
GlassBtn(gfx, b, x, y, w, h, a, arrow) {
    hot := b.hot.v, down := b.press.v, wob := b.wob.v, gx := 1.6 * wob - 1.2 * down, gy := -1.1 * wob - 0.9 * down
    fx := x - gx, fy := y - gy, fw := w + 2 * gx, fh := h + 2 * gy
    GlassBox(gfx, Mix(b.face, 0xFFFFFF, 0.14 * hot + 0.12 * down), fx, fy, fw, fh, 50, a)
    since := Ui.now - b.rip
    if (since < 420) {                  ; light spreads from where you clicked
        s1 := since / 420, far := 10 + s1 * Max(w, 40) * 0.8, keep := Clip(gfx, fx + 3, fy + 1, fw - 6, fh - 2)
        Gdip_FillEllipse(gfx, Brush(0xFFFFFF, 70 * (1 - s1) * a / 255), b.rx - far, b.ry - far, far * 2, far * 2), Unclip(gfx, keep)
    }
    if arrow {
        cx := x + w / 2 + 0, cy := y + h / 2, z := 4.4
        return Gdip_FillPolygon(gfx, Brush(0xFFFFFF, a), [[cx - arrow * z * 0.6, cy - z], [cx + arrow * z * 0.8, cy], [cx - arrow * z * 0.6, cy + z]])
    }
    if (b.text = "×" || b.text = "–")
        return Cross(gfx, b.text, x + w / 2, y + h / 2, 0xFFFFFF, a)
    Write_(gfx, b.text, x, y, w, h, b.kind = "big" ? 17 : b.kind = "chip" ? 12 : 14, b.ink, a)
}
