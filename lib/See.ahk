; How the macro looks at the game. Normally it takes a piece of the screen, which is the fastest way.
; If our menu or card is in front of that piece, it asks Windows for Roblox's own picture instead,
; so our windows can stay visible on streams without ever getting in the way.
global SawThrough := false              ; was the last look Roblox's own picture?
global SeeMs := 0                       ; how long that picture takes here
global Through := ""                    ; does Roblox's own picture work here? "" = not tested yet

Grab(spec) {                            ; "x|y|w|h" on the screen, returns a bitmap
    global SawThrough
    SawThrough := false
    b := StrSplit(spec, "|"), x := Integer(b[1]), y := Integer(b[2]), w := Integer(b[3]), h := Integer(b[4])
    if (InFront(x, y, w, h) && SeeThrough())
        if (bmp := FromRoblox(x, y, w, h)) {
            SawThrough := true
            return bmp
        }
    return Gdip_BitmapFromScreen(spec)
}
OurWindows() {
    out := []
    for win in [Menu1, Hud, PopUi.gui] {
        if (!win || !WinExist(win) || !DllCall("IsWindowVisible", "ptr", win.Hwnd) || WinGetMinMax(win) = -1)
            continue
        win.GetPos(&x, &y, &w, &h)
        out.Push([x, y, w, h, win = Hud])
    }
    return out
}
InFront(x, y, w, h) {
    whole := w > windowWidth * 0.9 && h > windowHeight * 0.9
    for r in OurWindows() {
        if (r[5] && whole && S["HudCorner"] = "Bottom left" && SeeMs > 40)
            continue                    ; slow PC: only a few tokens could be under the card there, speed matters more
        if (x < r[1] + r[3] && x + w > r[1] && y < r[2] + r[4] && y + h > r[2])
            return true
    }
    return false
}
; Roblox's own picture of its window, whatever is on top of it.
FromRoblox(x, y, w, h) {
    static mdc := 0, hbm := 0, old := 0, size := ""
    if !(hwnd := WinExist(S["Target"]))
        return 0
    try WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    catch
        return 0
    if (size != cw "x" ch) {
        if mdc
            SelectObject(mdc, old), DeleteObject(hbm), DeleteDC(mdc)
        mdc := CreateCompatibleDC(), hbm := CreateDIBSection(cw, ch, mdc), old := SelectObject(mdc, hbm), size := cw "x" ch
    }
    if !DllCall("PrintWindow", "ptr", hwnd, "ptr", mdc, "uint", 3)      ; 3 = the inside of the window, drawn by the graphics card
        return 0
    cut := CreateCompatibleDC(), part := CreateDIBSection(w, h, cut), was := SelectObject(cut, part)
    BitBlt(cut, 0, 0, w, h, mdc, x - cx, y - cy)
    bmp := Gdip_CreateBitmapFromHBITMAP(part)
    SelectObject(cut, was), DeleteObject(part), DeleteDC(cut)
    return bmp
}
; Checks once that this picture is real: it has to match the screen where nothing covers it.
SeeThrough() {
    global Through, SeeMs
    static testing := false
    if (Through != "" || testing)
        return Through = true
    testing := true
    UpdateWindow()
    same := all := 0, ms := 0
    loop 3 {
        t0 := A_TickCount
        a := FromRoblox(windowX, windowY, windowWidth, windowHeight), ms := A_TickCount - t0
        if !a
            break
        b := Gdip_BitmapFromScreen(windowX "|" windowY "|" windowWidth "|" windowHeight), own := OurWindows()
        loop 400 {
            px := Mod(A_Index * 97 + 13, windowWidth), py := Mod(A_Index * 61 + 7, windowHeight), hit := false
            for r in own
                if (windowX + px >= r[1] - 8 && windowX + px < r[1] + r[3] + 8 && windowY + py >= r[2] - 8 && windowY + py < r[2] + r[4] + 8)
                    hit := true
            if hit
                continue
            all++, same += Diff(Gdip_GetPixel(a, px, py) & 0xFFFFFF, Gdip_GetPixel(b, px, py) & 0xFFFFFF) < 40
        }
        Gdip_DisposeImage(a), Gdip_DisposeImage(b)
    }
    Through := all > 200 && same / all > 0.8 && ms < 90
    Log("Seeing through our own windows: " (Through ? "works" : "doesn't work here, so they hide from captures when they're in the way") " (" (all ? Round(same * 100 / all) : 0) "% match, " ms " ms)")
    SeeMs := ms, testing := false
    return Through
}
; Visible on streams and screen shares, always, if the macro can see through its windows. Only if
; that doesn't work on this PC does a window in the way get left out while the macro runs.
StreamCheck() {
    if (Running && Through = "" && WinActive(S["Target"]))
        SeeThrough()
    Capture(Menu1, Through = true || !(Running && WinGetMinMax(Menu1) != -1))
    if PopUi.gui
        Capture(PopUi.gui, Through = true || !Running)
    Capture(Hud, Through = true || !(Running && (S["HudCorner"] = "Top left" || S["HudCorner"] = "Bottom right")))
}
Capture(win, seen) {
    static last := Map()
    if (last.Has(win.Hwnd) && last[win.Hwnd] = seen)
        return
    last[win.Hwnd] := seen
    DllCall("SetWindowDisplayAffinity", "ptr", win.Hwnd, "uint", seen ? 0 : 0x11)
}
