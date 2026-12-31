; Sharing the mouse. You can use your second monitor while it farms: the macro holds the mouse button only
; while the pointer is over Roblox. Move it away and it's yours, the macro keeps walking with the keyboard.
; Leave it alone for a few seconds and it gets fetched back to collect again.
global WantHold := false, Holding := false, MouseSpot := 0, MouseMoved := 0

CursorSpot() {
    DllCall("GetCursorPos", "int64*", &spot := 0)
    return spot
}
OverGame() {
    MouseGetPos , , &over
    return over && over = WinExist(S["Target"])
}
HoldMouse() {
    global WantHold := true
    MouseTick(true)
}
LetGo() {
    global WantHold := false, Holding
    if Holding
        Click("Up"), Holding := false
}
MouseTick(now := false) {
    global Holding, MouseSpot, MouseMoved
    static last := 0
    if (!now && A_TickCount - last < 50)
        return
    last := A_TickCount, spot := CursorSpot()
    if (spot != MouseSpot)
        MouseSpot := spot, MouseMoved := last
    if !WantHold
        return
    if Holding {
        if !OverGame()                  ; you took the mouse
            Click("Up"), Holding := false
        else if !GetKeyState("LButton")
            Click "Down"
        return
    }
    if GetKeyState("LButton") || GetKeyState("RButton")
        return
    if !OverGame() {
        if (last - MouseMoved < 3000)
            return
        PointAt(350, offsetY + 100)
        Sleep 20
        MouseSpot := CursorSpot()
        if !OverGame()
            return
    }
    MouseGetPos &mx, &my                ; on the game's own buttons? Holding there would open and close its menus
    if (mx < 340 * UiSize && my < (offsetY + 780) * UiSize || my < (offsetY + 60) * UiSize)
        PointAt(350, offsetY + 100), Sleep(20), MouseSpot := CursorSpot()
    Click "Down"
    Holding := true
}
; On the way somewhere it's quicker, because there's nothing to steer by until it arrives.
; You clicked on something else. Roblox only listens to keys while it's in front, so go back to it right
; after your click. Only typing gets more time, so your words don't end up in the game.
BackToGame() {
    clicked := A_TickCount, typed := 0, text := A_Cursor = "IBeam", t0 := A_TickCount, told := 0
    KeyTouched()                        ; forget the keys from before
    loop {
        Sleep 20
        if !Running
            throw StopRun("stopped")
        if WinActive(S["Target"])
            return
        if !WinExist(S["Target"])
            throw StopRun("Roblox was closed.")
        if (GetKeyState("LButton") || GetKeyState("RButton")) {
            clicked := A_TickCount, text := A_Cursor = "IBeam"
            continue
        }
        if KeyTouched()
            typed := A_TickCount
        if (A_TickCount - clicked < 250 && A_Cursor = "IBeam")
            text := true
        if WinActive(Menu1) {
            if (A_TimeIdle < 6000)
                continue                ; you're in the menu, take your time
        } else if typed {
            if (A_TickCount - typed < 3500 && A_TickCount - t0 < 20000)      ; a key that got stuck looks like typing forever
                continue
        } else if (A_TickCount - clicked < (text ? 4000 : Here ? 250 : 80))
            continue                    ; a text box: you probably want to type
        if (!told && A_TickCount - t0 > 6000) {       ; so we can see in the log what's in the way
            told := 1
            try Log("Waiting for Roblox. In front: " WinGetProcessName("A") " (" WinGetTitle("A") ")")
        }
        try WinActivate S["Target"]
        if WinWaitActive(S["Target"], , 0.4) {
            Log("Back in the game after " Round((A_TickCount - t0) / 1000, 1) " s")
            return
        }
    }
}
; Was a keyboard key pressed since the last time? Volume and music keys don't count.
KeyTouched() {
    hit := false
    loop 215 {
        vk := A_Index + 7
        if (vk >= 0xA6 && vk <= 0xB7)
            continue
        if (DllCall("GetAsyncKeyState", "int", vk, "short") & 0x8001)
            hit := true
    }
    return hit
}
