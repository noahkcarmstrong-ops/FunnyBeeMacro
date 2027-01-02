; Messages: a small banner that drops down from the top edge of the game, in the empty space between the
; Roblox buttons and your honey, and slides back up by itself. Click it to send it back up early.
global PopUi := {gui: 0, mdc: 0, gfx: 0, y: 0, born: 0, life: 0, head: "", body: "", w: 420, h: 0, tone: 0, last: 0, leaving: 0, headH: 0, bodyH: 0}

Tell(msg) {
    global PopUi
    was := Critical("On")               ; or the menu's animation keeps pushing this back
    Log(msg)
    if !PopUi.gui {
        PopUi.gui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000 -DPIScale", "Funny Bee message")
        PopUi.gui.BackColor := "FFF048"
        PopUi.mdc := CreateCompatibleDC(), SelectObject(PopUi.mdc, CreateDIBSection(P(440), P(260), PopUi.mdc))
        PopUi.gfx := Gdip_GraphicsFromHDC(PopUi.mdc)
        Gdip_SetSmoothingMode(PopUi.gfx, 4), Gdip_SetTextRenderingHint(PopUi.gfx, 4)
        k := A_ScreenDPI / 96
        DllCall("gdiplus\GdipScaleWorldTransform", "ptr", PopUi.gfx, "float", k, "float", k, "int", 0)
        OnMessage(0x201, (w, l, m1, hwnd) => hwnd = PopUi.gui.Hwnd && !PopUi.leaving ? (PopUi.leaving := Tick(), 0) : "")
    }
    ; between the buttons on the left and the honey counter, hanging from the top of the game
    MonitorGetWorkArea(, &l, &t, &r)
    x0 := l, y0 := t, wide := r - l
    if ((hwnd := WinExist(S["Target"])) && WinGetMinMax(hwnd) != -1)
        try WinGetClientPos(&x0, &y0, &wide, , hwnd)
    room := (wide // 2 - Round(306 * UiSize) - Round(214 * UiSize)) * 96 / A_ScreenDPI
    PopUi.w := Max(300, Min(420, room))
    x := x0 + Max(Round(214 * UiSize), Round(214 * UiSize) + (wide // 2 - Round(306 * UiSize) - Round(214 * UiSize) - P(PopUi.w)) // 2)
    cut := RegExMatch(msg, "[.!?] ", &m) ? m.Pos : 0          ; the first sentence is the headline
    PopUi.head := cut ? SubStr(msg, 1, cut) : RegExReplace(msg, "\.$"), PopUi.body := cut ? SubStr(msg, cut + 2) : ""
    PopUi.headH := TextTall(PopUi.head, PopUi.w - 24, 17), PopUi.bodyH := PopUi.body = "" ? 0 : TextTall(PopUi.body, PopUi.w - 24, 13)
    PopUi.h := Max(38, 5 + PopUi.headH + PopUi.bodyH + 10)
    PopUi.tone := msg ~= "i)^(Sold|Claimed|Made it|Found|Quest done|Goal done|Tested)" ? 0x7BDD25 : msg ~= "i)^Stopped - " ? 0xFF9D14 : 0xE8503C
    PopUi.y := Spring(-PopUi.h - 6, 260, 21), PopUi.y.to := 0
    PopUi.born := PopUi.last := Tick(), PopUi.leaving := 0, PopUi.life := Max(4500, 2200 + StrLen(msg) * 55)
    PopFrame()                          ; the first picture, before it's on screen
    PopUi.gui.Show("NoActivate x" x " y" y0 " w" P(PopUi.w) " h" P(PopUi.h + 10))
    StreamCheck()
    SetTimer PopFrame, 10
    Critical was
}
PopFrame() {
    now := Tick(), dt := Min(0.04, (now - PopUi.last) / 1000), PopUi.last := now, age := now - PopUi.born
    if (!PopUi.leaving && age > PopUi.life)
        PopUi.leaving := now
    w := PopUi.w, h1 := PopUi.h
    if PopUi.leaving {
        s1 := (now - PopUi.leaving) / 240
        if (s1 >= 1) {
            SetTimer PopFrame, 0
            PopUi.gui.Hide()
            return
        }
        up := (Theme.flat ? 0 : 5 * Sin(Min(1, s1 * 2.5) * 3.14)) - (h1 + 6) * s1 ** 2.2       ; a small tug down, then it rolls up
    } else
        StepSpring(PopUi.y, dt), up := Min(9, PopUi.y.v)
    gfx := PopUi.gfx
    RoundBox(gfx, 0x8A5A08, 0, up - 40, w, h1 + 40, 12)
    RoundBox(gfx, 0xFFF048, 2.5, up - 40, w - 5, h1 + 37.5, 10)
    WrapText(gfx, PopUi.head, 12, up + 5, w - 24, PopUi.headH + 3, 17, 0x1F2A30)
    if (PopUi.body != "")
        WrapText(gfx, PopUi.body, 12, up + 5 + PopUi.headH, w - 24, PopUi.bodyH + 3, 13, 0x5A4A0C)
    left := PopUi.leaving ? 0 : Max(0, 1 - age / PopUi.life)            ; how long it stays
    RoundBox(gfx, PopUi.tone, 12, up + h1 - 7, (w - 24) * left, 3, 1.5)
    rgn := DllCall("CreateRoundRectRgn", "int", 0, "int", P(up - 40), "int", P(w) + 1, "int", P(up + h1) + 1, "int", P(24), "int", P(24), "ptr")
    DllCall("SetWindowRgn", "ptr", PopUi.gui.Hwnd, "ptr", rgn, "int", 0)
    if DllCall("IsWindowVisible", "ptr", PopUi.gui.Hwnd)                ; stay in front of the menu
        DllCall("SetWindowPos", "ptr", PopUi.gui.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x13)
    hdc := DllCall("GetDC", "ptr", PopUi.gui.Hwnd, "ptr")
    BitBlt(hdc, 0, 0, P(w), P(h1 + 10), PopUi.mdc, 0, 0)
    DllCall("ReleaseDC", "ptr", PopUi.gui.Hwnd, "ptr", hdc)
}
WrapFormat() {
    static fmt := 0
    if !fmt
        DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "int", 0, "ptr*", &fmt), DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fmt, "int", 1)
    return fmt
}
TextTall(text, w, size) {
    Write_(PopUi.gfx, " ", 0, 0, 1, 1, size, 0)          ; makes sure the font is loaded
    rect := Buffer(16, 0), out := Buffer(16, 0)
    NumPut("float", 0, "float", 0, "float", w, "float", 1000, rect)
    DllCall("gdiplus\GdipMeasureString", "ptr", PopUi.gfx, "wstr", text, "int", -1, "ptr", Ui.fonts[size], "ptr", rect, "ptr", WrapFormat(), "ptr", out, "ptr", 0, "ptr", 0)
    return NumGet(out, 12, "float")
}
WrapText(gfx, text, x, y, w, h, size, rgb) {
    rect := Buffer(16)
    NumPut("float", x, "float", y, "float", w, "float", h, rect)
    DllCall("gdiplus\GdipDrawString", "ptr", gfx, "wstr", text, "int", -1, "ptr", Ui.fonts[size], "ptr", rect, "ptr", WrapFormat(), "ptr", Brush(rgb))
}
