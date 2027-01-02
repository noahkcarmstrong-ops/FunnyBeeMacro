; Sharing the mouse. You can use your second monitor while it farms: the macro holds the mouse button only
; while the pointer is over Roblox. Move it away and it's yours, the macro keeps walking with the keyboard.
; Leave it alone for 20 seconds and it gets fetched back to collect again.
global WantHold := false, Holding := false, MouseSpot := 0, MouseMoved := 0

; The last keys and clicks the macro sent and where the mouse was, to find out what opens the Roblox menu
global Sent := []
NoteKey(what) {
    Sent.Push([A_TickCount, what, CursorSpot()])
    if (Sent.Length > 30)
        Sent.RemoveAt(1)
}
SentKeys() {
    text := ""
    for v in Sent
        text .= ", " v[2] (InStr(v[2], "mouse") ? " at " (v[3] << 32 >> 32) "x" (v[3] >> 32) : "") " " (A_TickCount - v[1])
    return SubStr(text, 3) " ms ago, mouse at " (CursorSpot() << 32 >> 32) "x" (CursorSpot() >> 32)
}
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
        NoteKey("mouse up"), Click("Up"), Holding := false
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
            NoteKey("mouse up"), Click("Up"), Holding := false
        else if !GetKeyState("LButton")
            NoteKey("mouse down again"), Click("Down")
        return
    }
    if GetKeyState("LButton") || GetKeyState("RButton")
        return
    if !OverGame() {
        if (last - MouseMoved < 20000)      ; you may be scrolling or looking for something over there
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
    NoteKey("mouse down"), Click("Down")
    Holding := true
}
; On the way somewhere it's quicker, because there's nothing to steer by until it arrives.
; You clicked on something else. Roblox only listens to keys while it's in front, so it goes back the moment you let go of the
; button. When you start typing there (TypeTo), your window gets the keyboard again until you're done.
BackToGame() {
    global TypeTo
    clicked := 0, right := 0, text := A_Cursor = "IBeam", t0 := A_TickCount, told := 0, other := 0
    typed := A_TickCount - TypedAt < 1000 ? TypedAt : 0
    KeyTouched()                        ; forget the keys from before
    loop {
        Sleep 10
        if !Running
            throw StopRun("stopped")
        if WinActive(S["Target"])
            return
        if !WinExist(S["Target"])
            throw StopRun("Roblox was closed.")
        other := WinExist("A") || other
        if (GetKeyState("LButton") || GetKeyState("RButton")) {
            clicked := A_TickCount, text := A_Cursor = "IBeam", right := GetKeyState("RButton")
            continue
        }
        if KeyTouched()
            typed := A_TickCount
        if WinActive(Menu1) {
            if (A_TimeIdle < 6000)
                continue                ; you're in the menu, take your time
        } else if typed {
            if (A_TickCount - typed < 1800 && A_TickCount - t0 < 20000)      ; a key that got stuck looks like typing forever
                continue
        } else if (A_TickCount - clicked < 30 || (right || WinExist("ahk_class #32768")) && A_TickCount - Max(clicked, t0) < 4000)
            continue                    ; a right click opens a menu, and that closes when something else comes in front
        if (!told && A_TickCount - t0 > 6000) {       ; so we can see in the log what's in the way
            told := 1
            try Log("Waiting for Roblox. In front: " WinGetProcessName("A") " (" WinGetTitle("A") ")")
        }
        try WinActivate S["Target"]
        if WinWaitActive(S["Target"], , 0.4) {
            Log("Back in the game after " A_TickCount - t0 " ms")
            if (other && other != WinExist(S["Target"]) && (text || typed))
                TypeTo := other, ListenForTyping()
            return
        }
    }
}
global TypeTo := 0, TypedAt := 0, TypeEar := 0
; You clicked into a text box and the game is in front again. Your first letter goes to that text box instead of the game, and it
; comes back in front so you can type on. The macro's own keys don't count.
ListenForTyping() {
    global TypeEar
    if (TypeEar && TypeEar.InProgress)
        TypeEar.Stop()
    TypeEar := InputHook("L0 I1 T20"), TypeEar.KeyOpt("{All}", "N"), TypeEar.OnKeyDown := TypingStarted, TypeEar.Start()
}
TypingStarted(ear, vk, sc) {
    global TypedAt
    static waiting := []
    name := GetKeyName(Format("vk{:x}sc{:x}", vk, sc))
    if (StrLen(name) > 1 && name != "Space" && name != "Backspace")
        return                          ; arrows, volume, Shift and so on do what they always do
    waiting.Push("{Blind}{" Format("vk{:x}sc{:x}", vk, sc) "}")
    if (waiting.Length > 1)
        return                          ; a fast typer: the first letter is still bringing the window back
    TypedAt := A_TickCount
    if (Running && WinExist(TypeTo))
        try WinActivate(TypeTo), WinWaitActive(TypeTo, , 0.3)
    keys := waiting, waiting := [], ear.Stop()
    for key in keys
        Send key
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
