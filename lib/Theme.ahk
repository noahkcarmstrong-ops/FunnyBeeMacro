; Themes. The menu is written in the colors of Funny Bee, and every other theme says what each of those colors becomes.
global THEMES := ["Funny Bee", "Black", "White"]
global Theme := {name: "Funny Bee", flat: false, map: Map()}
; what it is:            background  title     ink       soft ink  softer    box       box lit   row lit   accent    accent lip  accent ink  tab off   tab off ink  card      card on   message
global THEME_COLORS := Map(
    "Black", {c: [0x141619, 0x1C1F23, 0xECEEF1, 0xA3A9B2, 0x868D97, 0x272B31, 0x343941, 0x22262B, 0x4A515C, 0x363B44, 0xFAFBFC, 0x23272C, 0xB9BFC8, 0x1F2327, 0x2C5B3A, 0x1C1F23], title: 0xF4F5F7},
    "White", {c: [0xF3F4F6, 0xFDFDFE, 0x1B1F24, 0x59616C, 0x737B87, 0xE3E6EB, 0xD6DAE1, 0xEAECF0, 0x2E343D, 0x1E232A, 0xFBFCFD, 0xE1E4E9, 0x3A414B, 0xFCFCFD, 0xC4EBCB, 0xFEFEFF], title: 0x1B1F24})
ApplyTheme(name := "") {
    global Theme
    name := THEME_COLORS.Has(name) ? name : "Funny Bee"
    if (name = "Funny Bee")
        Theme := {name: name, flat: false, map: Map()}
    else {
        d := THEME_COLORS[name], c := d.c, dark := name = "Black"
        Theme := {name: name, flat: true, title: d.title, head: c[2], line: dark ? 0x2B2F35 : 0xDADDE3, offInk: c[13], map: Map(
            0xEFDC4A, c[1], 0x1F2A30, c[3], 0x7A4A00, c[3], 0x7A6B12, c[4], 0x6B5E10, c[4], 0x8A7A1C, c[5], 0x5A4A0C, c[4]
            , 0xCDBB36, c[6], 0xDCCB4C, c[7], 0xFFFBC8, c[8], 0xFF9D14, c[9], 0xB07515, c[10], 0xFFC04D, c[9], 0x3B2300, c[11]
            , 0xF7E98A, c[12], 0xC9B43A, c[12], 0xFFF9CF, c[14], 0xF1F4F6, c[14], 0xC9F58A, c[15], 0xFFF048, c[16], 0x8A5A08, c[10]
            , 0x7BDD25, 0x3FA864, 0x4E9414, 0x2F8450, 0x0F3300, 0xFAFEFB, 0xE8503C, 0xD0524A, 0x97291B, 0xA53D37, 0x9C2A1B, 0xA53D37, 0x3A0E0A, 0xFEFAFA
            , 0xFC4B3C, c[9], 0xA92E24, c[10], 0xCFFF6A, 0x6FD494, 0x5A4306, 0x0A1016, 0xB05A00, dark ? 0xF0A35A : 0x9A4B00
            , 0x7DC852, dark ? 0x3B7F4B : 0x7FD081, 0x58C322, dark ? 0x45985A : 0x6AC76E, 0xE08474, dark ? 0x7A3D38 : 0xE99A8D, 0xD9DDE0, dark ? 0x30353C : 0xCBD3DA
            , 0xA9B0A4, dark ? 0x3A3F46 : 0xB3BAC2, 0xC9C3B8, dark ? 0x2D3137 : 0xD3D7DC, 0x6F7B84, c[5], 0x3F8F12, dark ? 0x7ED492 : 0x2C7A3F
            , 0xB0452F, dark ? 0xF09080 : 0xB0402F, 0xC0392B, dark ? 0xF09080 : 0xBB382B, 0x8A2F1E, dark ? 0xF5B0A4 : 0x82301F)}
    }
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
NextTheme() => StepRow(C["Theme"], 1)
; The box over the game gets the same colors
ThemeHud() {
    Hex := (rgb) => Format("{:06X}", T_(rgb))
    Hud.BackColor := Hex(0xEFDC4A)
    H.title.Opt("Background" (Theme.flat ? Format("{:06X}", Theme.head) : "FFF940")), H.title.SetFont("c" (Theme.flat ? Format("{:06X}", Theme.title) : "1F2A30"))
    H.back.Opt("Background" (Theme.flat ? Hex(0xCDBB36) : "A08412")), H.bar.Opt("Background" (Theme.flat ? Hex(0x7BDD25) : "FF9D14"))
    for ctrl in [H.status, H.info, H.boost, H.plan*]
        ctrl.SetFont("c" Hex(0x1F2A30))
    try WinRedraw(Hud)
}
; The title bar without honey and without the bee: a calm strip with the name on the left
FlatTitle(gfx) {
    Gdip_FillRectangle(gfx, Brush(Theme.head), 0, 0, Ui.w + 2, 46), Gdip_FillRectangle(gfx, Brush(Theme.line), 0, 45.5, Ui.w + 2, 1)
    Write_(gfx, "Funny Bee Macro", 18, 0, 210, 46, 17, Theme.title, 255, 0)
    PaintBtn(gfx, Ui.look, 238, 10, 32, 26, 9, 255), PaintBtn(gfx, Ui.min, 276, 10, 32, 26, 9, 255), PaintBtn(gfx, Ui.close, 314, 10, 32, 26, 9, 255)
    ThemeIcon(gfx, 254, 23)
}
; The theme button: a little round one, half dark, half light
ThemeIcon(gfx, x, y) {
    ink := T_(0x3B2300), Gdip_FillEllipse(gfx, Brush(ink), x - 6.5, y - 6.5, 13, 13)
    Gdip_FillPie(gfx, Brush(T_(0xFF9D14)), x - 4.8, y - 4.8, 9.6, 9.6, -90, 180)
}
