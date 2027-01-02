; The menu. Everything is drawn by hand so it can move: buttons are little springs, values slide in
; from the side you clicked, rows drop in when it opens, and a bee flies loops in the corner.
global Ui := {rows: [], btns: [], fonts: Map(), brushes: Map(), hover: 0, down: 0, edit: 0, t: 0, shown: 0
    , h: 0, tab: "Farm", bee: {x: 60, y: 22, trail: []}, drops: [], sparks: [], tip: "", hook: 0, w: 360, busy: 0, anim: false, home: 0, icon: 0, mdc: 0, gfx: 0, now: 0, drew: 0, pump: 0, painting: false, clear: false, back: 0, high: 0}
global MENU_ROWS := []

; ---- small helpers
; A precise clock in milliseconds. The normal one only moves every 16, which makes motion stutter.
Tick() {
    static f := 0
    if !f
        DllCall("QueryPerformanceFrequency", "int64*", &f)
    DllCall("QueryPerformanceCounter", "int64*", &n := 0)
    return n * 1000 / f
}
NextFrame() {                           ; wait until the monitor shows the next picture
    t0 := Tick()
    if (DllCall("dwmapi\DwmFlush") || Tick() - t0 < 1)
        DllCall("Sleep", "uint", Max(1, Round(15 - Mod(t0, 16))))
}
Spring(v := 0, k := 420, c := 26) => {v: v, to: v, s: 0, k: k, c: c}
StepSpring(p, dt) {
    if (Theme.flat && !Theme.glass) {   ; plain themes: a short even fade, no bounce
        p.v := Abs(p.to - p.v) < 0.01 ? p.to : p.v + (p.to - p.v) * (1 - Exp(-dt * 20)), p.s := 0
        return p.v != p.to
    }
    loop 2 {                            ; two small steps keep it stable when a frame is late
        p.s += ((p.to - p.v) * p.k - p.s * p.c) * dt / 2
        p.v += p.s * dt / 2
    }
    if (Abs(p.to - p.v) < 0.001 && Abs(p.s) < 0.01)
        p.v := p.to, p.s := 0
    return p.v != p.to || p.s != 0
}
Mix(a, b, t) {                          ; blend two colors
    t := Max(0, Min(1, t)), out := 0, a := T_(a), b := T_(b)
    for sh in [16, 8, 0]
        out |= Round((a >> sh & 255) + ((b >> sh & 255) - (a >> sh & 255)) * t) << sh
    if (a >> 24 || b >> 24)             ; glass: how solid it is gets blended too
        out |= Round((a >> 24 || 255) + ((b >> 24 || 255) - (a >> 24 || 255)) * t) << 24
    return out
}
Brush(rgb, alpha := 255) {
    c := T_(rgb), key := Round(alpha * (c >> 24 ? (c >> 24) / 255 : 1)) << 24 | c & 0xFFFFFF
    if !Ui.brushes.Has(key) {
        if (Ui.brushes.Count > 600) {
            for k, b in Ui.brushes
                Gdip_DeleteBrush(b)
            Ui.brushes := Map()
        }
        Ui.brushes[key] := Gdip_BrushCreateSolid(key)
    }
    return Ui.brushes[key]
}
RoundBox(gfx, rgb, x, y, w, h, r, alpha := 255) {
    if (w < 1 || h < 1)
        return
    if (Theme.glass && (c := T_(rgb)) >> 24 && c >> 24 < 255)
        return GlassBox(gfx, c, x, y, w, h, r, alpha)
    r := Min(r, w / 2, h / 2), d := r * 2, path := Gdip_CreatePath()
    for a in [[x, y, 180], [x + w - d, y, 270], [x + w - d, y + h - d, 0], [x, y + h - d, 90]]
        DllCall("gdiplus\GdipAddPathArc", "ptr", path, "float", a[1], "float", a[2], "float", d, "float", d, "float", a[3], "float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "ptr", path)
    Gdip_FillPath(gfx, Brush(rgb, alpha), path), Gdip_DeletePath(path)
}
Write_(gfx, text, x, y, w, h, size, rgb, alpha := 255, align := 1) {
    if (alpha < 3 || text = "")
        return
    if (Theme.glass && size < 11)       ; small letters on glass need a bit more
        size++
    if !Ui.fonts.Has("family") {
        family := 0
        for name in ["Bahnschrift", "Segoe UI", "Arial", "Tahoma"]
            if !(DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", name, "ptr", 0, "ptr*", &family) || !family)
                break
        if !family
            DllCall("gdiplus\GdipGetGenericFontFamilySansSerif", "ptr*", &family)
        Ui.fonts["family"] := family, Ui.high := HowHigh()
    }
    if !Ui.fonts.Has(size) {
        DllCall("gdiplus\GdipCreateFont", "ptr", Ui.fonts["family"], "float", size, "int", 1, "int", 2, "ptr*", &font := 0)
        Ui.fonts[size] := font
    }
    if !Ui.fonts.Has("a" align) {
        DllCall("gdiplus\GdipCreateStringFormat", "int", 0x1000, "int", 0, "ptr*", &fmt := 0)
        DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fmt, "int", align)
        DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)
        Ui.fonts["a" align] := fmt
    }
    y += Ui.high * size                 ; to the real middle
    rect := Buffer(16)
    if (Theme.glass && (T_(rgb) >> 8 & 255) > 150) {     ; a soft shadow, so white stays readable on anything
        NumPut("float", x + 0.3, "float", y + 1, "float", w, "float", h, rect)
        DllCall("gdiplus\GdipDrawString", "ptr", gfx, "wstr", text, "int", -1, "ptr", Ui.fonts[size], "ptr", rect, "ptr", Ui.fonts["a" align], "ptr", Brush(0x000000, alpha * 0.65))
        NumPut("float", x - 0.5, "float", y + 0.3, rect)
        DllCall("gdiplus\GdipDrawString", "ptr", gfx, "wstr", text, "int", -1, "ptr", Ui.fonts[size], "ptr", rect, "ptr", Ui.fonts["a" align], "ptr", Brush(0x000000, alpha * 0.2))
    }
    NumPut("float", x, "float", y, "float", w, "float", h, rect)
    DllCall("gdiplus\GdipDrawString", "ptr", gfx, "wstr", text, "int", -1, "ptr", Ui.fonts[size], "ptr", rect, "ptr", Ui.fonts["a" align], "ptr", Brush(rgb, alpha))
}

; Fonts hang their capitals higher or lower than the middle of a line. This draws one big H and looks how far off it is, for letters of size 1
HowHigh() {
    bmp := Gdip_CreateBitmap(200, 200), g1 := Gdip_GraphicsFromImage(bmp), Gdip_GraphicsClear(g1, 0xFF000000), Gdip_SetTextRenderingHint(g1, 4)
    Write_(g1, "H", 0, 0, 200, 200, 100, 0xFEFEFE), Gdip_DeleteGraphics(g1), top := low := 0
    loop 199 {
        y := A_Index
        loop 40
            if ((Gdip_GetPixel(bmp, A_Index * 5 - 1, y) & 255) > 128) {
                top := top || y, low := y
                break
            }
    }
    Gdip_DisposeImage(bmp)
    return top ? Max(-0.25, Min(0.25, (100 - (top + low) / 2) / 100)) : 0
}
; ---- building
NoQuest(*) => S["Quest"] = "Off"
BuildMenu() {
    global Menu1, C := Map(), MENU_ROWS
    Menu1 := Gui("+AlwaysOnTop -Caption +MinimizeBox +SysMenu -DPIScale", "Funny Bee Macro")
    Menu1.BackColor := "EBD844"
    MENU_ROWS := OptionRows()           ; what's in every tab: Options.ahk
    Ui.btns := [], Ui.rows := []
    for i, d in MENU_ROWS {
        on := RowOn(d)
        row := {d: d, i: Mod(i - 1, 9) + 1, open: Spring(on ? 1 : 0, 300, 24), enter: Spring(0, 170, 17), old: "", slide: Spring(1, 260, 24), dir: 1, focus: Spring(0), list: d.HasProp("list")}
        row.enter.to := 0
        Ui.rows.Push(row)
        if row.list
            row.left := AddBtn("<", 34, row, StepRow.Bind(row, -1)), row.right := AddBtn(">", 34, row, StepRow.Bind(row, 1)), row.pill := AddBtn("", 0, row, d.key ~= "^Field" ? OpenPicker.Bind(d.key) : StepRow.Bind(row, 1), "pill")
        else
            row.pill := AddBtn("", 0, row, d.HasProp("act") ? d.act : EditRow.Bind(row), "pill")
        C[d.key] := row
    }
    Ui.start := AddBtn("Start  F1", 0, 0, () => StartMacro(), "big", 0x7BDD25, 0x4E9414, 0x0F3300)
    Ui.stop := AddBtn("Stop  F3", 0, 0, () => StopMacro("Stopped"), "big", 0xE8503C, 0x97291B, 0x3A0E0A)
    Ui.go := AddBtn("Go to field", 0, 0, () => TestRoute())
    Ui.here := AddBtn("Farm this zone  F2", 0, 0, () => StartMacro(true))
    Ui.min := AddBtn("–", 0, 0, () => ToggleMenu())
    Ui.close := AddBtn("×", 0, 0, () => ExitApp(), "", 0xFC4B3C, 0xA92E24)
    Ui.go.tool := Ui.here.tool := true
    Ui.tabBtns := []
    for name in SETTING_TABS
        b := AddBtn(name, 0, 0, OpenTab.Bind(name), "tab"), b.tab := name, Ui.tabBtns.Push(b)
    Ui.drop := Spring(13, 320, 24), Ui.fade := Spring(1, 300, 35), Ui.tabs := Spring(1, 300, 26), Ui.panel := Spring(0, 300, 26), ColorTabs(), BuildQuestTab(), Ui.zones := Spring(0, 300, 26), BuildZoneTab(), BuildHivePage()
    Ui.tools := Spring(NoQuest() ? 1 : 0, 300, 26)
    Ui.h := Spring(TargetHeight(), 300, 26)
    Menu1.OnEvent("Close", (*) => ExitApp())
    OnMessage(0x200, MenuMove), OnMessage(0x201, MenuDown), OnMessage(0x203, MenuDown), OnMessage(0x202, MenuUp)
    OnMessage(0x47, (w, l, m, hwnd) => IsSet(Menu1) && Menu1 && hwnd = Menu1.Hwnd ? BackFollow() : ""), OnMessage(0x5FE, FramePump), OnMessage(0x112, MenuCommand), OnMessage(0x0F, MenuPaint), OnMessage(0x14, (w, l, m, hwnd) => hwnd = Menu1.Hwnd ? 1 : "")
    try DllCall("dwmapi\DwmSetWindowAttribute", "ptr", Menu1.Hwnd, "int", 33, "int*", 2, "int", 4)      ; round corners and a shadow on Windows 11
    ApplyTheme(S["Theme"])
    Menu1.Show("w" P(Ui.w) " h" P(Ui.h.v))
    ShapeMenu()
    Ui.shown := Tick()
    SetTimer MenuFrame, 15
}
AddBtn(text, size, row, act, kind := "", face := 0xFF9D14, lip := 0xB07515, ink := 0x3B2300) {
    b := {text: text, row: row, act: act, kind: kind, face: face, lip: lip, ink: ink, x: 0, y: 0, w: 0, h: 0
        , hot: Spring(0, 300, 26), press: Spring(0, 900, 26), wob: Spring(0, 600, 13), rip: 0, rx: 0, ry: 0}
    Ui.btns.Push(b)
    return b
}
RowGap() => 36
RowOn(d) => (d.HasProp("tab") ? d.tab : "Farm") = Ui.tab && (!d.HasProp("show") || d.show())
OpenTab(name) {
    StopEdit()
    global ZTAB_H := name = "Hive" ? 200 : 424
    Ui.tab := name, ColorTabs(), ShowRows()
}
ColorTabs() {
    at := Ui.tab = "Pick" ? "Farm" : Ui.tab = "Hive" ? "You" : Ui.tab
    for b in Ui.tabBtns
        b.face := b.tab = at ? 0xFF9D14 : 0xF7E98A, b.lip := b.tab = at ? 0xB07515 : 0xC9B43A, b.tab = at && (Ui.drop.to := 13 + (A_Index - 1) * 56.2)
}
ShowRows() {
    static shown := "Farm"
    for r in Ui.rows
        on := RowOn(r.d) ? 1 : 0, Theme.flat && on && !r.open.to && (r.enter.v := 0, r.enter.to := 1), Calm(r.open, on)
    if (Theme.flat && shown != Ui.tab)
        Ui.fade.v := 0
    shown := Ui.tab, Ui.fade.to := 1
    Calm(Ui.panel, Ui.tab = "Quests" ? 1 : 0), Calm(Ui.zones, Ui.tab = "Pick" || Ui.tab = "Hive" ? 1 : 0), Calm(Ui.tools, Ui.tab = "Farm" ? 1 : 0)
    was := Ui.h.v, Calm(Ui.h, TargetHeight())
    if (Ui.h.v != was)
        ShapeMenu()
    Wake()
}
TargetHeight() {
    n := 0
    for row in Ui.rows
        n += row.open.to
    return 64 + 42 * Ui.tabs.to + QTAB_H * Ui.panel.to + ZTAB_H * Ui.zones.to + n * RowGap() + 8 + 54 + 42 * Ui.tools.to + 82
}
ShapeMenu() {
    w := P(Ui.w), h := P(Ui.h.v)
    Menu1.GetPos(, , &w0, &h0)
    if (w0 != w || h0 != h)
        Menu1.Move(, , w, h)
    if Theme.flat
        return DllCall("SetWindowRgn", "ptr", Menu1.Hwnd, "ptr", 0, "int", 0)
    rgn := DllCall("CreateRoundRectRgn", "int", 0, "int", 0, "int", w + 1, "int", h + 1, "int", round1 := P(24), "int", round1, "ptr")
    DllCall("SetWindowRgn", "ptr", Menu1.Hwnd, "ptr", rgn, "int", 0)
}

; ---- what the buttons do
StepRow(row, step) {
    Cycle(row.d.key, row.d.list, step)
}
Cycle(key, list, step) {
    i := Mod(IndexOf(list, S[key]) - 1 + step + list.Length, list.Length) + 1
    SlideTo(key, list[i], step)
}
SlideTo(key, value, step := 1) {
    row := C[key]
    if (S[key] != value)
        row.old := RowText(row), row.dir := step, row.slide.v := 0, row.slide.s := 0, row.slide.to := 1
    S[key] := value
    SetTimer(SaveSettings, -700)
    if (key = "Goal")
        GoalSwitched()
    if (key = "Quest") {
        if (!NoQuest() && S["Goal"] != GOALS[1])
            S["Goal"] := GOALS[1], GoalSwitched()       ; a quest ends when it's done, a hidden goal shouldn't end it sooner
    }
    if (key = "Theme")
        ApplyTheme(value)
    if (key ~= "^Field")
        Turns.i := 1, Turns.at := 0
    ShowRows()
}
RowText(row) {
    text := String(S[row.d.key])
    if (row.d.key = "Server")
        return text = "" ? "Paste link" : "Saved"
    if (row.d.key = "Quest" && Picked().Length > 1)
        return Picked().Length " quests"
    if (row.d.key = "HiveNr")
        return MyHive() ? "Hive " MyHive() : "Not set"
    if (row.d.key = "Bees" && text = "" && Ui.edit != row)
        return "?"
    if (row.d.key = "GoalAmount" && S["Goal"] = HoneyGoal && Ui.edit != row && IsNumber(text))
        return text >= 1000000000 ? ShortHoney(Integer(text)) : Commas(Integer(text))
    return Short(text)
}
Short(text) => StrLen(text) > 19 ? SubStr(text, 1, 18) ".." : text
EditRow(row) {
    if (Ui.edit = row)
        return
    StopEdit()
    Ui.edit := row, row.focus.to := 1, row.typed := ""
    Ui.hook := InputHook("L0")
    Ui.hook.KeyOpt("{Enter}{Tab}{Escape}", "E"), Ui.hook.KeyOpt("{Backspace}", "N")
    Ui.hook.OnChar := (hook, ch) => TypeIn(row, ch)
    Ui.hook.OnKeyDown := (hook, vk, sc) => (vk = 8 ? TypeIn(row, "back") : "")
    Ui.hook.OnEnd := (hook) => (hook.EndReason = "EndKey" ? StopEdit() : "")
    Ui.hook.Start()
    Wake()
}
TypeIn(row, ch) {
    if (Ui.edit != row)
        return
    if (ch = "back")
        row.typed := SubStr(row.typed = "" ? S[row.d.key] : row.typed, 1, -1), S[row.d.key] := row.typed
    else if (ch ~= "^[\d.]$" && StrLen(row.typed) < 6 || row.d.key = "GoalAmount" && S["Goal"] = HoneyGoal && ch ~= "i)^[\d.,kmbt]$" && StrLen(row.typed) < 15)
        row.typed .= ch, S[row.d.key] := row.typed      ; typing replaces the old number
    else
        return
    row.pill.wob.s := 6
    SetTimer(SaveSettings, -700), Wake()
}
StopEdit() {
    if !Ui.edit
        return
    row := Ui.edit, Ui.edit := 0, row.focus.to := 0
    if (row.d.key = "GoalAmount" && S["Goal"] = HoneyGoal && (n := Amount(S["GoalAmount"])))
        S["GoalAmount"] := n, SetTimer(SaveSettings, -700)     ; "150m" turns into 150,000,000
    FixNumber(row.d.key)
    if Ui.hook
        Ui.hook.Stop(), Ui.hook := 0
    Wake()
}
ShowSetup() => Wake()
ToggleMenu() => WinGetMinMax(Menu1) = -1 ? ShowMenu() : HideMenu()
; Minimizing swoops the menu down into the taskbar. Opening pops it back out of its icon.
HideMenu() {
    if (Ui.anim || WinGetMinMax(Menu1) = -1)
        return
    StopEdit()
    Menu1.GetPos(&x, &y, &w, &h)
    Ui.home := [x, y]                   ; it comes back exactly here
    Swoop(x, y, w, h, false)
    if !Theme.glass
        WinSetTransparent 0, Menu1      ; put it back to full size while nobody can see it
    Menu1.Move(x, y, w, h)
    Menu1.Minimize()
    Ui.anim := false, BackFollow()
}
ShowMenu() {
    if (Ui.anim || WinGetMinMax(Menu1) != -1)
        return
    DllCall("GetCursorPos", "int64*", &spot := 0), mx := spot << 32 >> 32, my := spot >> 32
    MonitorGetWorkArea(, , , , &floor)
    if (my >= floor)                    ; you clicked the taskbar, so that's where the icon is
        Ui.icon := mx
    if !Theme.glass
        WinSetTransparent 0, Menu1
    Menu1.Restore()
    Menu1.GetPos(&x, &y)
    if Ui.home
        x := Ui.home[1], y := Ui.home[2]
    w := P(Ui.w), h := P(Ui.h.v)
    for row in Ui.rows
        row.enter.v := 1, row.enter.s := 0, row.enter.to := 1
    Ui.shown := Tick() - 5000
    Swoop(x, y, w, h, true)
    Menu1.Move(x, y, w, h)
    if !Theme.glass
        WinSetTransparent "Off", Menu1
    Ui.anim := false
    ShapeMenu(), Wake(), StreamCheck()
    for b in Theme.flat && !Theme.glass ? [] : Ui.btns                    ; the landing makes every button jiggle a little
        b.wob.s := 7
}
Swoop(x, y, w, h, opening) {
    Ui.anim := true
    MonitorGet(, &left, , &right, &bottom)
    tx := Ui.icon ? Ui.icon : (left + right) / 2, t0 := Tick(), long := opening ? 420 : 260
    PaintMenu(Ui.gfx, true)
    if Theme.glass {                    ; see-through windows can't fade, so it's just there
        if opening
            Menu1.Move(x, y, w, h), ShapeMenu(), Blit()
        return
    }
    if Theme.flat {                     ; plain themes only fade
        if opening
            Menu1.Move(x, y, w, h), ShapeMenu(), Blit()
        loop {
            p1 := Min(1, (Tick() - t0) / 130), WinSetTransparent(Round(255 * (opening ? p1 : 1 - p1)), Menu1)
            if (p1 >= 1)
                return
            NextFrame()
            Sleep -1
        }
    }
    loop {
        p1 := Min(1, (Tick() - t0) / long)
        if opening {
            q := p1 - 1, e := 1 - (1 + 2.1 * q ** 3 + 1.1 * q ** 2)      ; shoots out a bit too far, then settles
        } else
            e := p1 ** 2.4
        deep := Max(0, e)
        sw := Max(8, w * (1 - 0.86 * e)), sh := Max(8, h * (1 - 0.9 * deep + 0.05 * Sin(deep * 3.14)) * (e < 0 ? 1 - e * 0.5 : 1))
        cx := x + w / 2 + (tx - x - w / 2) * deep ** 1.3, base := y + h + (bottom - y - h) * deep
        WinSetTransparent Round(255 * Max(0, Min(1, 1.25 - deep * 1.2))), Menu1
        Menu1.Move(Round(cx - sw / 2), Round(base - sh), Round(sw), Round(sh))
        round1 := P(24 * (1 - deep) + 10 * deep)
        rgn := DllCall("CreateRoundRectRgn", "int", 0, "int", 0, "int", Round(sw) + 1, "int", Round(sh) + 1, "int", round1, "int", round1, "ptr")
        DllCall("SetWindowRgn", "ptr", Menu1.Hwnd, "ptr", rgn, "int", 0)
        hdc := DllCall("GetDC", "ptr", Menu1.Hwnd, "ptr")
        DllCall("SetStretchBltMode", "ptr", hdc, "int", 4)
        DllCall("StretchBlt", "ptr", hdc, "int", 0, "int", 0, "int", Round(sw), "int", Round(sh), "ptr", Ui.mdc, "int", 0, "int", 0, "int", w, "int", h, "uint", 0xCC0020)
        DllCall("ReleaseDC", "ptr", Menu1.Hwnd, "ptr", hdc)
        if (p1 >= 1)
            break
        NextFrame()
        Sleep -1
    }
}
; Clicking the taskbar icon asks Windows to minimize or restore. We do it ourselves, with style.
MenuCommand(w, l, msg, hwnd) {
    if (hwnd != Menu1.Hwnd)
        return
    if ((w & 0xFFF0) = 0xF020 || (w & 0xFFF0) = 0xF120) {
        SetTimer((w & 0xFFF0) = 0xF020 ? HideMenu : ShowMenu, -1)
        return 0
    }
}

; ---- mouse
At(l) => [(l << 48 >> 48) * 96 / A_ScreenDPI, (l << 32 >> 48) * 96 / A_ScreenDPI]
BtnAt(x, y) {
    for b in Ui.btns
        if (b.w && x >= b.x && x < b.x + b.w && y >= b.y - 2 && y < b.y + b.h + 5 && (!b.row || b.row.open.v > 0.7) && (!b.HasProp("tool") || Ui.tools.v > 0.7) && (!b.HasProp("tab") || b.kind = "tab" || b.tab = Ui.tab))
            return b
    return 0
}
MenuMove(w, l, msg, hwnd) {
    if (hwnd != Menu1.Hwnd)
        return
    p1 := At(l), Ui.mx := p1[1], Ui.my := p1[2]
    b := BtnAt(p1[1], p1[2])
    if (b != Ui.hover) {
        if Ui.hover
            Ui.hover.hot.to := 0
        Ui.hover := b
        if b
            b.hot.to := 1
        Wake()
    }
}
MenuDown(w, l, msg, hwnd) {
    if (hwnd != Menu1.Hwnd)
        return
    p1 := At(l), b := BtnAt(p1[1], p1[2])
    if (!b || !b.row || b.row != Ui.edit)
        StopEdit()
    if !b {
        if (p1[2] < 56)
            PostMessage(0xA1, 2, , , Menu1)     ; drag by the title
        return
    }
    Ui.down := b, b.press.to := 1, b.rip := Tick(), b.rx := p1[1], b.ry := p1[2]
    DllCall("SetCapture", "ptr", Menu1.Hwnd)
    Wake()
}
MenuUp(w, l, msg, hwnd) {
    if !(b := Ui.down)
        return
    DllCall("ReleaseCapture")
    Ui.down := 0, b.press.to := 0, p1 := At(l)
    if (BtnAt(p1[1], p1[2]) = b) {
        b.press.v := Max(b.press.v, 0.8), b.wob.s := Theme.flat && !Theme.glass ? 0 : 14     ; even a quick tap gives a full squash
        loop Theme.flat ? 0 : 7
            Ui.sparks.Push({x: p1[1], y: p1[2], vx: Random(-90, 90), vy: Random(-150, -30), t: Tick(), c: b.face})
        SetTimer b.act, -1
    }
    Wake()
}
MenuPaint(w, l, msg, hwnd) {
    if (hwnd = Menu1.Hwnd && Ui.mdc && !Ui.anim && !Ui.painting)
        Blit()
}

; ---- frames
Wake() {
    Ui.busy := Tick()
    if !Running
        PostMessage(0x5FE, 0, 0, , Menu1)
    else
        SetTimer MenuFrame, 15
}
; Frames follow the monitor: draw one, wait for the screen, draw the next. While the macro is working
; a slower timer does it instead, so the menu never holds up the walking.
FramePump(w, l, msg, hwnd) {
    static inside := false
    if (inside || hwnd != Menu1.Hwnd || Running || Ui.anim || WinGetMinMax(Menu1) = -1)
        return 0
    inside := true
    Critical
    Ui.pump := Tick()
    if (Ui.pump - Ui.busy < 400 || Ui.pump - Ui.drew > 13)
        OneFrame()
    NextFrame()
    Critical "Off"
    Sleep -1                            ; let clicks and mouse moves in
    inside := false
    PostMessage(0x5FE, 0, 0, , Menu1)
    return 0
}
MenuFrame() {
    static pace := 0
    if Ui.anim
        return
    want := 100
    if (WinGetMinMax(Menu1) = -1)
        want := 250
    else if (Tick() - Ui.pump > 80) {   ; the fast loop isn't running
        Critical
        if !Running
            PostMessage(0x5FE, 0, 0, , Menu1)
        OneFrame(Running)
        Critical "Off"
        want := Tick() - Ui.busy < 400 ? 15 : Running ? 100 : 33
    }
    if (want != pace || want = 15)
        SetTimer MenuFrame, want
    pace := want
}
OneFrame(lazy := false) {
    static last := 0, n := 0, cost := 0, gap := 0, worst := 0, was := false
    now := Tick(), step := last ? now - last : 15, dt := Min(0.04, step / 1000), last := now, moving := false
    MouseGetPos , , &over
    if (Ui.hover && over != Menu1.Hwnd && !Ui.down)
        Ui.hover.hot.to := 0, Ui.hover := 0
    if (Ui.edit && !WinActive(Menu1))
        StopEdit()                      ; clicked somewhere else, so stop taking keys
    for i, row in Ui.rows {
        if (now - Ui.shown > i * 28)    ; one after the other
            row.enter.to := 1
        for sp in [row.enter, row.open, row.slide, row.focus]
            if (sp.v != sp.to || sp.s)
                moving := StepSpring(sp, dt) || moving
    }
    for b in Ui.btns
        for sp in [b.hot, b.press, b.wob]
            if (sp.v != sp.to || sp.s)
                moving := StepSpring(sp, dt) || moving
    for sp in [Ui.drop, Ui.fade, Ui.tools, Ui.tabs, Ui.panel, Ui.zones, QTab.move]
        if (sp.v != sp.to || sp.s)
            moving := StepSpring(sp, dt) || moving
    if StepSpring(Ui.h, dt)
        ShapeMenu(), moving := true
    i := Ui.sparks.Length
    while (i > 0) {
        sp := Ui.sparks[i]
        sp.x += sp.vx * dt, sp.y += sp.vy * dt, sp.vy += 500 * dt, moving := true
        if (now - sp.t > 480)
            Ui.sparks.RemoveAt(i)
        i--
    }
    if (moving || Ui.edit)
        Ui.busy := now
    if (lazy && now - Ui.busy > 400)    ; while the macro works, only draw when something changes
        return
    Ui.t := now / 1000, Ui.drew := now
    DrawMenu()
    if (moving && was && !Running && n < 600) {     ; keep an eye on how smooth it is on this PC
        n++, cost += Tick() - now, gap += step, worst := Max(worst, step)
        if (n = 600)
            Log("Menu: " Round(n * 1000 / gap) " frames a second, " Round(cost / n, 1) " ms to draw one, longest wait " Round(worst) " ms")
    }
    was := moving
}
DrawMenu() {
    if (Ui.anim || Ui.painting)
        return
    static hbm := 0, size := 0
    k := A_ScreenDPI / 96, w := P(Ui.w), h := P(900)
    if (size != w) {
        Ui.mdc := CreateCompatibleDC(), hbm := CreateDIBSection(w, h, Ui.mdc), SelectObject(Ui.mdc, hbm), size := w
        Ui.gfx := Gdip_GraphicsFromHDC(Ui.mdc)
        Gdip_SetSmoothingMode(Ui.gfx, 5), DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", Ui.gfx, "int", 2), Gdip_SetTextRenderingHint(Ui.gfx, 4)
        DllCall("gdiplus\GdipScaleWorldTransform", "ptr", Ui.gfx, "float", k, "float", k, "int", 0)
    }
    Ui.painting := true
    PaintMenu(Ui.gfx)
    Ui.painting := false
    Blit()
}
Blit() {
    if Theme.glass
        return (GlassBlit(), BackFollow())
    hdc := DllCall("GetDC", "ptr", Menu1.Hwnd, "ptr")
    BitBlt(hdc, 0, 0, P(Ui.w), P(Ui.h.v), Ui.mdc, 0, 0)
    DllCall("ReleaseDC", "ptr", Menu1.Hwnd, "ptr", hdc)
}
Clip(gfx, x, y, w, h) {                 ; draw only inside this box, until Unclip
    DllCall("gdiplus\GdipSaveGraphics", "ptr", gfx, "uint*", &state := 0)
    Gdip_SetClipRect(gfx, x, y, w, h, 1)
    return state
}
Unclip(gfx, state) => DllCall("gdiplus\GdipRestoreGraphics", "ptr", gfx, "uint", state)
; Everything on the menu is a strip with a note of how it looked last time. Only strips that changed
; get drawn again, so a click costs a fraction of a full picture.
Looks(b) => b.hot.v " " b.press.v " " b.wob.v " " (Ui.now - b.rip < 460 ? Ui.now : 0) " "
PaintMenu(gfx, all := false) {
    static seen := Map(), sparked := 0, look := ""
    if (look != Theme.name)
        look := Theme.name, all := true
    t := Ui.t, H1 := Ui.h.v, Ui.now := Tick(), parts := []
    tabs := Max(0, Min(1, Ui.tabs.v)), y := 64.0 + 42 * Ui.tabs.v, looks1 := tabs " " Ui.tab " " (Theme.glass ? Ui.drop.v : "") " "
    for b in Ui.tabBtns
        looks1 .= Looks(b)
    parts.Push({id: "tabs", a: 58, b: 104, sig: looks1, draw: PaintTabs.Bind(gfx, tabs)})
    shade := Theme.flat ? 0.25 + 0.75 * Ui.fade.v : 1
    if (Ui.panel.v > 0.02)
        parts.Push({id: "quests", a: y - 2, b: y + QTAB_H * Ui.panel.v + 2, sig: Ui.panel.v " " shade " " QuestSig(), draw: PaintQuests.Bind(gfx, y, shade * Max(0, Min(1, Ui.panel.v)))})
    y += QTAB_H * Ui.panel.v
    if (Ui.zones.v > 0.02)
        parts.Push({id: "zones", a: y - 2, b: y + ZTAB_H * Ui.zones.v + 2, sig: Ui.zones.v " " shade " " (Ui.tab = "Hive" ? HiveSig() : ZoneSig()), draw: PaintZones.Bind(gfx, y, shade * Max(0, Min(1, Ui.zones.v)))})
    y += ZTAB_H * Ui.zones.v
    for row in Ui.rows {
        o := Max(0, Min(1, row.open.v))
        sig := y " " o " " row.enter.v " " row.slide.v " " row.focus.v " " Looks(row.pill) RowText(row)
        if row.list
            sig .= Looks(row.left) Looks(row.right)
        else
            sig .= S["Goal"]
        if (Ui.edit = row)
            sig .= Mod(Ui.now, 900) < 450
        parts.Push({id: A_Index, a: y - 5, b: y + 37, sig: sig, draw: PaintRow.Bind(gfx, row, y, o)})
        y += RowGap() * Max(0, row.open.v)
    }
    y += 8
    e := Ui.rows[Ui.rows.Length].enter.v, y += Theme.flat ? 0 : (1 - e) * 26
    if Theme.flat                       ; the big buttons simply stay
        e := 1
    alpha := 255 * Max(0, Min(1, e)), base := y " " alpha " "
    glow := Running ? 0 : Round(0.5 + 0.5 * Sin(t * 2.6), 2)
    parts.Push({id: "big", a: y - 8, b: y + 51, sig: base glow S["Quest"] Looks(Ui.start) Looks(Ui.stop), draw: PaintBig.Bind(gfx, y, alpha, glow)})
    open := Max(0, Min(1, Ui.tools.v)), fade := alpha * open ** 2, base .= Round(open, 3) " " S["Quest"] " "
    if (open > 0.02) {
        parts.Push({id: "mid", a: y + 47, b: y + 94, sig: base Looks(Ui.go) Looks(Ui.here), draw: PaintMid.Bind(gfx, y - 20 * (1 - open), fade)})
    }
    y -= 84 - 42 * open
    parts.Push({id: "foot", a: y + 134, b: H1 + 4, sig: base H1 Ui.tab MyHive() S["Field"] S["BarY"] SpeedText() Upd.state Sight.state, draw: PaintFoot.Bind(gfx, y, alpha)})
    parts.Push({id: "top", a: 0, b: 61, sig: Theme.flat ? Theme.name Looks(Ui.min) Looks(Ui.close) : t, draw: Honey.Bind(gfx, t)})     ; last, the honey hangs over the rows
    redo := []
    for part in parts {
        if (all || !seen.Has(part.id) || seen[part.id] != part.sig)
            redo.Push([part.a, part.b])
        seen[part.id] := part.sig
    }
    static lastY := 0
    if (y != lastY)                     ; everything below moved: wipe where it was, or a slow frame leaves a ghost of the text
        redo.Push([Min(y, lastY) + 40, H1 + 4]), lastY := y
    static lastH := 0
    if (Theme.glass && lastH != H1)     ; the edge goes all the way around
        lastH := H1, redo := [[0, H1 + 6]]
    if sparked                          ; wipe the old sparks
        redo.Push(sparked)
    sparked := 0
    for sp in Ui.sparks
        sparked := sparked ? [Min(sparked[1], sp.y - 6), Max(sparked[2], sp.y + 6)] : [sp.y - 6, sp.y + 6]
    if sparked
        redo.Push(sparked)
    Gdip_SetClipRect(gfx, 0, 0, 0, 0)
    for band in redo
        Gdip_SetClipRect(gfx, 0, band[1], Ui.w + 2, band[2] - band[1], 2)
    if Theme.glass
        GlassBack(gfx, Ui.w, H1)
    else
        Gdip_FillRectangle(gfx, Brush(0xEFDC4A), 0, 0, Ui.w + 2, H1 + 6)
    loop Theme.flat ? 0 : 5 {           ; soft light bands across the yellow
        x := A_Index * 110 - 100
        Gdip_FillPolygon(gfx, Brush(0xFFF27A, 38), [[x, 0], [x + 46, 0], [x - 90, 640], [x - 136, 640]])
    }
    for part in parts
        for band in redo
            if (part.a < band[2] && part.b > band[1]) {
                part.draw.Call()
                break
            }
    for sp in Ui.sparks {
        a := 1 - (Ui.now - sp.t) / 480
        if (a > 0)
            Gdip_FillEllipse(gfx, Brush(sp.c, 230 * a), sp.x - 3 * a, sp.y - 3 * a, 6 * a, 6 * a)
    }
    if Theme.glass
        GlassRim(gfx, Ui.w, H1)
    Gdip_ResetClip(gfx)
}
PaintTabs(gfx, open) {
    if Theme.glass
        return GlassTabs(gfx, open)
    for b in Ui.tabBtns
        if (open > 0.03)
            PaintBtn(gfx, b, 13 + (A_Index - 1) * 56.2, 66 - 14 * (1 - open), 53, 26, 10, 255 * open ** 2)
}
PaintBig(gfx, y, alpha, glow) {
    if !Theme.flat
        RoundBox(gfx, 0xCFFF6A, 12 - glow * 2, y - 4 - glow * 2, 166 + glow * 4, 50 + glow * 4, 18, 70 * glow * alpha / 255)
    Ui.start.text := NoQuest() ? "Start  F1" : "Start quest  F1"
    PaintBtn(gfx, Ui.start, 16, y, 158, 38, 16, alpha), PaintBtn(gfx, Ui.stop, 186, y, 158, 38, 16, alpha)
}
PaintMid(gfx, y, alpha) {
    PaintBtn(gfx, Ui.here, 16, y + 54, 190, 30, 13, alpha), PaintBtn(gfx, Ui.go, 216, y + 54, 128, 30, 13, alpha)
}
SpeedText() {                           ; "Speed 46 = 29.7 + Haste x4 + Bear"
    if !Speed_OK()
        return "Speed gets read when you start"
    base := Round(S["Speed"], 1)
    return Running && SpeedNow && SpeedWhy != "" ? "Speed " Round(SpeedNow) " = " base SpeedWhy : "Speed " base
}
PaintFoot(gfx, y, alpha) {
    need := PLACES[S["Field"]].bees
    Write_(gfx, Ui.tab != "Farm" ? TabHint() : !NoQuest() ? QuestFoot() : S["Field"] (need ? " needs " need " bees" : " is open to everyone"), 16, y + 136, 328, 18, 12, 0x6B5E10, alpha)
    Write_(gfx, S["BarY"] != "" ? SpeedText() (Running && SpeedWhy != "" ? "" : "   -   version " VERSION) : "Ready   -   version " VERSION, 16, y + 154, 328, 18, 12, 0x8A7A1C, alpha)
    if ((state := Sight.state != "" ? Sight.state : Upd.state) != "")
        Write_(gfx, state, 16, y + 170, 328, 18, 11, InStr(state, "up to") ? 0x8A7A1C : 0xB05A00, alpha)
}
; The title bar: flowing honey with a drip, and the bee.
Honey(gfx, t) {
    if Theme.flat
        return FlatTitle(gfx)
    keep := Clip(gfx, 0, 0, Ui.w + 2, 61)
    pts := [[0, 0]]
    loop 31 {
        x := (A_Index - 1) * 12
        pts.Push([x, 51 + 2.4 * Sin(x / 26 + t * 1.5) + 1.6 * Sin(x / 13 - t * 1.1)])
    }
    pts.Push([360, 0])
    low := []
    for p1 in pts
        low.Push([p1[1], p1[2] ? p1[2] + 4 : 0])
    Gdip_FillPolygon(gfx, Brush(0xE9A414), low), Gdip_FillPolygon(gfx, Brush(0xFFF048), pts)
    loop 4 {
        x := 14 + A_Index * 74 + 6 * Sin(t + A_Index), y := 11 + 4 * Sin(t * 1.3 + A_Index * 2)
        Gdip_FillEllipse(gfx, Brush(0xFFFFFF, 60), x, y, 9 + A_Index, 7)
    }
    pop := Min(1, (Tick() - Ui.shown) / 260)
    Write_(gfx, "Funny Bee Macro", 54 - 16 * (1 - pop), 3, 216, 46, 21, 0x1F2A30, 255 * pop, 0)
    PaintBtn(gfx, Ui.min, 274, 9, 34, 28, 11, 255), PaintBtn(gfx, Ui.close, 314, 9, 34, 28, 11, 255)
    ; the left corner bee flies loops and looks where it's going
    Bee(gfx, 25 + 9 * Sin(t * 1.5), 27 + 5 * Sin(t * 3), t, 0.85 * Cos(t * 1.5), 8, Running)
    Unclip(gfx, keep)
}
; Our own blocky bee: a real little cube that turns the way it flies. turn: 0 faces you, + faces right.
Bee(gfx, x, y, t, turn := 0.6, size := 9, busy := false) {
    ca := Cos(turn), sa := Sin(turn), dip := 0.42
    Pt := (px, py, pz) => [x + (px * ca + pz * sa) * size, y + (py + (pz * ca - px * sa) * dip) * size]
    Face := (rgb, list, alpha := 255) => Gdip_FillPolygon(gfx, Brush(rgb, alpha), list)
    flap := Sin(t * (busy ? 55 : 38)) * 0.5 + 0.35
    Wing(sd) {
        Face(0xFFFFFF, [Pt(sd * 0.25, -1, 0.45), Pt(sd * 1.75, -1.3 - flap, 0.35), Pt(sd * 1.75, -1.3 - flap, -0.65), Pt(sd * 0.25, -1, -0.35)], 205)
        Face(0xBFE6F5, [Pt(sd * 0.7, -1.1 - flap * 0.3, 0.25), Pt(sd * 1.5, -1.23 - flap * 0.84, 0.2), Pt(sd * 1.5, -1.23 - flap * 0.84, -0.45), Pt(sd * 0.7, -1.1 - flap * 0.3, -0.3)], 170)
    }
    sd := sa > 0 ? -1 : 1               ; the side of the cube we can see
    Wing(-sd)                           ; the far wing goes behind
    Face(0xE09A10, [Pt(sd, -1, -1), Pt(sd, -1, 1), Pt(sd, 1, 1), Pt(sd, 1, -1)])
    for b in [[-0.75, -0.3], [0.05, 0.5]]
        Face(0x1B2024, [Pt(sd, -1, b[1]), Pt(sd, -1, b[2]), Pt(sd, 1, b[2]), Pt(sd, 1, b[1])])
    Face(0xFFD84A, [Pt(-1, -1, -1), Pt(1, -1, -1), Pt(1, -1, 1), Pt(-1, -1, 1)])
    for b in [[-0.75, -0.3], [0.05, 0.5]]
        Face(0x30363B, [Pt(-1, -1, b[1]), Pt(1, -1, b[1]), Pt(1, -1, b[2]), Pt(-1, -1, b[2])])
    if (ca > 0) {
        Face(0xFFC21A, [Pt(-1, -1, 1), Pt(1, -1, 1), Pt(1, 1, 1), Pt(-1, 1, 1)])
        lid := Mod(t, 3.7) < 0.12 ? 0.1 : 1
        for ex in [-0.45, 0.45] {       ; two matching eyes with a sparkle
            Face(0x1B2024, [Pt(ex - 0.17, 0.02 - 0.3 * lid, 1), Pt(ex + 0.17, 0.02 - 0.3 * lid, 1), Pt(ex + 0.17, 0.02 + 0.3 * lid, 1), Pt(ex - 0.17, 0.02 + 0.3 * lid, 1)])
            if (lid = 1)
                Face(0xFFFFFF, [Pt(ex - 0.08, -0.2, 1), Pt(ex + 0.12, -0.2, 1), Pt(ex + 0.12, 0.02, 1), Pt(ex - 0.08, 0.02, 1)])
        }
        for ex in [-0.72, 0.72]         ; rosy cheeks
            Face(0xFF8F6B, [Pt(ex - 0.15, 0.4, 1), Pt(ex + 0.15, 0.4, 1), Pt(ex + 0.15, 0.58, 1), Pt(ex - 0.15, 0.58, 1)], 220)
        Face(0x1B2024, [Pt(-0.24, 0.42, 1), Pt(-0.1, 0.42, 1), Pt(-0.06, 0.54, 1), Pt(0.06, 0.54, 1), Pt(0.1, 0.42, 1), Pt(0.24, 0.42, 1), Pt(0.13, 0.7, 1), Pt(-0.13, 0.7, 1)])       ; smile
    }
    Wing(sd)
}
PaintRow(gfx, row, y, open) {
    e := Max(0, row.enter.v), dx := Theme.flat ? 0 : (1 - e) * -40, a := 255 * Min(1, e) * open
    if (a < 4) {
        for b in [row.pill, row.list ? row.left : 0, row.list ? row.right : 0]
            if b
                b.w := 0
        return
    }
    hot := row.pill.hot.v
    if row.list
        hot := Max(hot, row.left.hot.v, row.right.hot.v)
    if (hot > 0.01 && !Theme.flat)
        RoundBox(gfx, 0xFFFBC8, 8 + dx, y - 3, 344, 34, 14, 105 * hot * a / 255)
    Write_(gfx, row.d.label, 18 + dx + (Theme.flat ? 0 : 3 * hot), y, 110, 28, 15, Mix(0x1F2A30, 0x7A4A00, hot * 0.6), a, 0)
    ; the value: slides in from the side you clicked
    if row.list
        x := 162, w := 146
    else
        x := 128, w := row.d.key = "GoalAmount" && S["Goal"] = HoneyGoal ? 132 : 92
    b := row.pill, b.x := x + dx, b.y := y, b.w := w, b.h := 28
    grow := Theme.flat ? 0 : 1.6 * b.hot.v + 1.2 * b.wob.v - 1.5 * b.press.v
    if (row.focus.v > 0.01)
        RoundBox(gfx, 0xFF9D14, x + dx - 3, y - 3, w + 6, 34, 14, 255 * row.focus.v * a / 255)
    RoundBox(gfx, Mix(0xCDBB36, 0xDCCB4C, b.hot.v), x + dx - grow, y - grow / 2, w + grow * 2, 28 + grow, 11, a)
    if !Theme.flat
        RoundBox(gfx, 0xFFFFFF, x + dx + 4, y + 2, w - 8, 9, 5, 34 * a / 255)
    keep := Clip(gfx, x + dx, y - 2, w, 32)
    s1 := row.slide.v, text := RowText(row), far := Theme.flat ? 0 : w * 0.8
    if (s1 < 0.97 && row.old != "")
        Write_(gfx, row.old, x + dx - row.dir * s1 * far, y, w, 28, 15, 0x1F2A30, a * Max(0, 1 - s1 * (Theme.flat ? 2.2 : 1.6)))
    if (Ui.edit = row && Mod(Tick(), 900) < 450)
        text .= "|"
    Write_(gfx, text, x + dx + row.dir * (1 - s1) * far, y, w, 28, 15, 0x1F2A30, a * Max(0, Min(1, Theme.flat ? s1 * 2 - 0.9 : s1 * 1.5)))
    Unclip(gfx, keep)
    if row.list {
        PaintBtn(gfx, row.left, 126 + dx, y + (Theme.flat ? 1.5 : 0), 31, 25, 10, a, -1), PaintBtn(gfx, row.right, 313 + dx, y + (Theme.flat ? 1.5 : 0), 31, 25, 10, a, 1)
    } else {
        hint := row.d.key = "GoalAmount" ? (S["Goal"] = HoneyGoal ? "honey" : S["Goal"] = "Bags" ? "bags" : "minutes") : row.d.hint
        Write_(gfx, hint, 138 + w + dx, y, 206 - w, 28, 13, 0x7A6B12, a, 0)
    }
}
; A button is a face on a lip. Hover lifts and lights it, a press pushes it into the lip, and letting
; go makes it bounce. Arrows lean the way they point.
PaintBtn(gfx, b, x, y, w, h, r, a, arrow := 0) {
    b.x := x, b.y := y, b.w := w, b.h := h
    hot := b.hot.v, down := b.press.v, wob := b.wob.v
    if Theme.glass
        return GlassBtn(gfx, b, x, y, w, h, a, arrow)
    if Theme.flat {                     ; no lip and no shine: a clean shape that gets a little lighter and gives in when pressed
        dip := 0, fx := x + dip, fy := y + dip, fw := w - 2 * dip, h -= 2 * dip, r := Min(r, 9), off := b.face = 0xF7E98A
        RoundBox(gfx, Mix(b.face, Theme.name = "White" && off ? 0x000000 : 0xFFFFFF, 0.12 * hot + 0.14 * down), fx, fy, fw, h, r, a)
        ink := off ? Theme.offInk : b.ink, size := b.kind = "big" ? 17 : b.kind = "tab" || b.kind = "chip" ? 12 : 14
        if (b.text = "×" || b.text = "–")
            return Cross(gfx, b.text, fx + fw / 2, fy + h / 2, ink, a)
        if !arrow
            return Write_(gfx, b.text, fx, fy, fw, h, size, ink, a)
        cx := fx + fw / 2, cy := fy + h / 2, z := 4.4
        return Gdip_FillPolygon(gfx, Brush(ink, a), [[cx - arrow * z * 0.6, cy - z], [cx + arrow * z * 0.8, cy], [cx - arrow * z * 0.6, cy + z]])
    }
    lift := 2 * hot - 5 * down + 2.4 * wob, fat := 1.4 * hot + 2.2 * wob - 1.6 * down
    RoundBox(gfx, 0x5A4306, x - fat + 1, y + 6, w + fat * 2 - 2, h + 1, r, 46 * a / 255)
    RoundBox(gfx, b.lip, x - fat, y + 4, w + fat * 2, h, r, a)
    fx := x - fat, fy := y - lift, fw := w + fat * 2, face := Mix(b.face, 0xFFFFFF, 0.2 * hot - 0.06 * down)
    RoundBox(gfx, face, fx, fy, fw, h, r, a)
    RoundBox(gfx, 0xFFFFFF, fx + 4, fy + 2, fw - 8, h * 0.36, r * 0.6, (38 + 34 * hot) * a / 255)
    since := Tick() - b.rip
    if (since < 420) {                  ; a ring of light from where you clicked
        s1 := since / 420, far := 12 + s1 * Max(w, 40)
        keep := Clip(gfx, fx + 2, fy + 1, fw - 4, h - 2)
        Gdip_FillEllipse(gfx, Brush(0xFFFFFF, 120 * (1 - s1) * a / 255), b.rx - far, b.ry - far, far * 2, far * 2)
        Unclip(gfx, keep)
    }
    if arrow {
        cx := fx + fw / 2 + arrow * (2.5 * hot + 3 * wob), cy := fy + h / 2, z := 5 + hot
        Gdip_FillPolygon(gfx, Brush(b.ink, a), [[cx - arrow * z * 0.7, cy - z], [cx + arrow * z * 0.9, cy], [cx - arrow * z * 0.7, cy + z]])
    } else
        Write_(gfx, b.text, fx, fy, fw, h, b.kind = "big" ? 19 : b.text = "×" || b.text = "–" ? 20 : b.kind = "tab" ? 12 : b.kind = "chip" ? 12 : 15, b.ink, a)
}
