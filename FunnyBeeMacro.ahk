; Funny Bee Macro v0.2 - Bee Swarm Simulator auto farmer
; Copyright (C) 2026 the Funny Bee Macro authors. Free software under the GNU GPL v3 (see LICENSE.md).
; Uses routes, images and Haste detection from Natro Macro, Copyright (C) Natro Team, GPL v3:
; https://github.com/NatroTeam/NatroMacro
; Reads text with OCR by Descolada, MIT license (lib\OCR-LICENSE.txt): https://github.com/Descolada/OCR
; Only presses keys, clicks and looks at the screen. It never touches Roblox itself.
#Requires AutoHotkey v2.0
#SingleInstance Force
#WinActivateForce
#Warn All, StdOut                       ; never a window that waits for a click
#Warn Unreachable, Off
#Warn LocalSameAsGlobal, Off
#ErrorStdOut
OnError(NoPopup)
#MaxThreadsPerHotkey 1
SendMode "Event"
SetKeyDelay -1, -1
CoordMode "Pixel", "Client"
CoordMode "Mouse", "Client"
SetWorkingDir A_ScriptDir
try TraySetIcon(A_ScriptDir "\FunnyBeeMacro.exe")      ; started from the .ahk file it would wear AutoHotkey's logo
try DllCall("shell32\SetCurrentProcessExplicitAppUserModelID", "wstr", "FunnyBee.Macro")
try DllCall("SetThreadDpiAwarenessContext", "ptr", -3, "ptr")     ; real pixels on every monitor, also when they're scaled differently
#Include lib\Gdip_All.ahk
#Include lib\Gdip_ImageSearch.ahk
#Include lib\Images.ahk
#Include lib\Map.ahk
#Include lib\Walk.ahk
#Include lib\Tokens.ahk
#Include lib\Places.ahk
#Include lib\Quest.ahk
#Include lib\Ants.ahk
#Include lib\Givers.ahk
#Include lib\Theme.ahk
#Include lib\Menu.ahk
#Include lib\See.ahk
#Include lib\Popup.ahk
#Include lib\Speed.ahk
#Include lib\Danger.ahk
#Include lib\Honey.ahk
#Include lib\Zone.ahk
#Include lib\Solid.ahk
#Include lib\Know.ahk
#Include lib\Claim.ahk
#Include lib\Rejoin.ahk
#Include lib\Tour.ahk
#Include lib\Mouse.ahk
#Include lib\Update.ahk
#Include lib\Sight.ahk
#Include lib\Chams.ahk
#Include lib\Flowers.ahk
#Include lib\EnvMap.ahk
#Include lib\Env.ahk
#Include lib\Patterns.ahk
#Include lib\Options.ahk
#Include lib\QuestRead.ahk
#Include lib\QuestMenu.ahk
#Include lib\QuestBook.ahk
#Include lib\QuestTab.ahk
#Include lib\ZoneTab.ahk
#Include lib\World.ahk
#Include lib\OldWays.ahk
#Include lib\Scene.ahk

global VERSION := "0.48.21"
global NEWS := "Always starts in the right direction after a reset, also at hive 1. Sees every bear form. Updates arrive within seconds."    ; the popup after an update says this. Change it with every VERSION
global INI := A_ScriptDir "\settings.ini"
global PATTERNS := ["Most optimal", "Figure 8", "Sweep", "Snake", "X snake", "Corner snake", "Squares", "Diamonds", "Lines"]
global GOALS := ["Until I press Stop", "Honey", "Minutes", "Bags"]
; Scan codes, so it works on any keyboard layout
global KEYMAP := Map("w", "sc011", "a", "sc01E", "s", "sc01F", "d", "sc020", "space", "sc039", "e", "sc012"
    , "comma", "sc033", "period", "sc034", "esc", "sc001", "r", "sc013", "enter", "sc01C", "lookup", "sc149", "lookdown", "sc151", "zoomout", "sc018", "zoomin", "sc017")
global S := Map()              ; settings
global Running := false, PausedMs := 0, FieldLocked := false
global PosX := 0, PosY := 0, Shots := 0, ShotTime := 0   ; tiles from the middle of the field
global SAFE_FIELD := "Sunflower"        ; no mobs live here
global Deaths := Map(), AvoidUntil := Map(), DangerShots := 0
global TrackTime := 0, Grass := Map(), Skip := [], HopOk := true
global TurnGoal := -1, HiveTiles := 0
global FlewTo := "", LastSpeed := 0, CameBy := ""
global Cam := 0, RouteCam := 0, Dirs := ""   ; where the camera and the route are facing, 0 = the hives
global Here := 0, FixCount := 0, SpeedFix := 1, OdoX := 0, OdoY := 0, Patch := 0, FlyTime := 0, FlyDue := 0, HopAll := false
global AtHome := false, ViewKnown := false      ; do we know which way the camera points?
global CamChecked := 0, FedAt := -999999, FarmedAt := -999999, SellNow := false, BoostText := "", BoostTime := 0, NameTime := 0
global SELL_AT := 95
global Held := Map()           ; keys we are holding down
global Stat := {start: 0, bags: 0, tokens: 0, status: "Ready", pct: -1, field: "", honey: 0, honey0: 0, honeyTime: 0}
global windowX := 0, windowY := 0, windowWidth := 0, windowHeight := 0, offsetY := 0, RealW := 0, RealH := 0, UiSize := 1
global base_movespeed := 28, hasty_guard := false, gifted_hasty := false

class StopRun extends Error {
}

DirCreate "logs"
LoadSettings()
if (IniRead(INI, "App", "version", "") != VERSION) {   ; a new version gets a fresh try at every way to travel
    IniDelete(INI, "Misses"), IniDelete(INI, "Ways")
    IniWrite VERSION, INI, "App", "version"
}
S["Goal"] := GOALS[1]                    ; always starts on "Until I press Stop"
Critical                                ; first everything below, then the menu may animate. Its frames would keep pushing the rest of this back
BuildHud()
BuildMenu()
OnExit((*) => (ReleaseAll(), SaveSettings()))
SetTimer UpdateHud, 250
SetTimer SelfUpdate, 3000
SetTimer WatchHands, 40
SetTimer CheckReader, -5000

Hotkey "F1", (*) => StartMacro()
Hotkey "F2", (*) => Running ? StopMacro("Stopped") : StartMacro(true), "T2"     ; T2: so a second F2 can stop what the first one started
Hotkey "F3", (*) => StopMacro("Stopped")
Hotkey "F4", (*) => ToggleMenu()
Hotkey "F6", (*) => SlideTo("Chams", S["Chams"] = "On" ? "Off" : "On")
Hotkey "F7", (*) => Calibrate()
Hotkey "F8", (*) => Snapshot("snapshot")
if A_Args.Length && A_Args[1] = "/start"
    SetTimer(() => StartMacro(), -500)
StartUpdates()
StartSight()
Critical "Off"
return

; When a newer version of the files lands in the folder, restart by itself (never mid-run).
SelfUpdate() {
    static first := FileStamp()
    if (!Running && FileStamp() != first) {
        pending := FileStamp()
        Sleep 3000
        if (Running || pending != FileStamp())
            return
        try {
            code := RunWait(ENGINE ' /ErrorStdOut /validate "' A_ScriptFullPath '"', , "Hide")
            if (!code && !Running && pending = FileStamp())
                Restart()
        }
    }
}
FileStamp() {
    stamp := FileGetTime(A_ScriptFullPath)
    loop files A_ScriptDir "\lib\*.ahk"
        stamp .= A_LoopFileTimeModified
    return stamp
}

; ---------------------------------------------------------------- settings
LoadSettings() {
    defaults := Map("Field", "Strawberry", "Pattern", "Most optimal", "Speed", 28, "Goal", GOALS[1]
        , "GoalAmount", 10, "Quest", "Off", "MaxHours", 8, "SprinklerKey", 1, "ResetWait", 8, "ConvertMinutes", 10
        , "Travel", "Smart", "Glider", "Glider", "Sprinkler", "Silver (2)", "StuckMinutes", 2, "Debug", 1, "BarLeft", "", "BarRight", "", "BarY", "", "HudCorner", "Bottom right", "Extras", "Off", "Chams", "Off", "Night", "On", "Server", "", "JoinTest", ""
        , "Target", "ahk_exe RobloxPlayerBeta.exe")
    for group in [defaults, OPTION_DEFAULTS]
        for key, def in group
            S[key] := IniRead(INI, "Settings", key, def)
    if (S["Bees"] = "" && Integer("0" IniRead(INI, "App", "bees", "0")) > 0)       ; it farmed in a zone that needs this many, so you have at least these
        S["Bees"] := Integer(IniRead(INI, "App", "bees", "0"))
    if !Tour.list.Length
        global SELL_AT := SellAt()
}
SaveSettings() {
    static saved := Map()               ; only touch the disk for what changed
    for key, val in S
        if (!saved.Has(key) || saved[key] != val)
            IniWrite(val, INI, "Settings", key), saved[key] := val
}
IndexOf(arr, v) {
    for i, x in arr
        if (x = v)
            return i
    return 1
}
Log(msg) {
    try FileAppend FormatTime(, "HH:mm:ss") "  " msg "`n", "logs\" FormatTime(, "yyyy-MM-dd") ".txt"
}
Status(msg) {
    global StatusTime
    if (Stat.status != msg)
        Log(msg), StatusTime := A_TickCount
    Stat.status := msg
}

; ---------------------------------------------------------------- game-style drawing
; Colors match the game's yellow book menus. Every shape here is drawn by this script.
P(n) => Round(n * A_ScreenDPI / 96)
Box(x, y, w, h) => "x" P(x) " y" P(y) " w" P(w) " h" P(h) " "
Font(g, size, color := "1F2A30", weight := "bold") {
    g.SetFont("s" size " norm " weight " c" color, "Segoe UI")
    g.SetFont(, "Bahnschrift")              ; chunky font that comes with Windows 10 and 11
}
Round_(ctrl, w, h, r) {
    rgn := DllCall("CreateRoundRectRgn", "int", 0, "int", 0, "int", P(w) + 1, "int", P(h) + 1, "int", P(r), "int", P(r), "ptr")
    DllCall("SetWindowRgn", "ptr", ctrl.Hwnd, "ptr", rgn, "int", 1)
}
; A button with a darker lip underneath, like the ones in the game.

; ---------------------------------------------------------------- menu
; ---------------------------------------------------------------- on-screen card
BuildHud() {
    global Hud, H := {}
    Hud := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 +E0x08000000 -DPIScale")
    Hud.BackColor := "EBD844"
    Font(Hud, 12)
    H.title := Hud.AddText(Box(0, 0, 290, 30) "+0x200 Center BackgroundFFF940", "Funny Bee Macro")
    Font(Hud, 10)
    H.status := Hud.AddText(Box(12, 35, 266, 20) "+0x200 Center", "Ready")
    H.back := Hud.AddText(Box(12, 58, 266, 16) "BackgroundA08412")
    H.bar := Hud.AddText(Box(12, 58, 1, 16) "BackgroundFF9D14")
    H.width := 1
    H.info := Hud.AddText(Box(12, 78, 266, 20) "+0x200 Center", "")
    H.boost := Hud.AddText(Box(12, 98, 266, 20) "+0x200 Center", "")
    Font(Hud, 9)
    H.plan := []
    loop 3
        H.plan.Push(Hud.AddText(Box(10, 122 + (A_Index - 1) * 19, 270, 18) "+0x200", ""))
    H.shown := false, H.tall := 124
    ThemeHud()
}
UpdateHud() {
    if (!Running || S["Chams"] != "On" || !WinActive(S["Target"]))
        HideChams()
    StreamCheck()
    hwnd := WinExist(S["Target"])
    want := Running && hwnd && WinGetMinMax(hwnd) != -1
    if !want {
        if H.shown {
            Hud.Hide()
            H.shown := false
        }
        return
    }
    SetText(H.title, Quest.on && Quest.line != "" ? Quest.line : Stat.field (ZoneSure ? "" : "?"))
    live := FieldLocked && S["Chams"] = "On"
    SetText(H.boost, Running && SpeedNow ? "Speed " Round(SpeedNow, 1) (live ? StrReplace(SpeedWhy, " + ", "  ") : BoostText) : BoostText)
    SetText(H.status, Stat.status)
    width := Max(1, P(266 * Max(0, Stat.pct) / 100))
    if (width != H.width)
        H.bar.Move(, , width), H.width := width, H.bar.Redraw(), WinRedraw(Hud)
    SetText(H.info, InfoLine())
    tall := 124
    if Quest.on {                       ; now, next, and what it's waiting for
        try lines := [PlanNow(), PlanNext(), PlanLook()]
        catch
            lines := ["", "", ""]
        for i, line in lines
            SetText(H.plan[i], StrLen(line) > 40 ? SubStr(line, 1, 38) ".." : line), (line != "") && tall := 124 + i * 19 + 4
    }
    try WinGetClientPos &x, &y, &w, &h2, hwnd
    catch
        return
    px := InStr(S["HudCorner"], "left") ? x + P(14) : x + w - P(304)
    py := InStr(S["HudCorner"], "Top") ? y + P(90) : y + h2 - P(tall + 16)
    if (!H.shown || tall != H.tall) {
        H.tall := tall, Hud.Show("NoActivate w" P(290) " h" P(tall) " x" px " y" py)
        WinSetTransparent 245, Hud
        WinSetRegion "0-0 w" P(290) " h" P(tall) " r" P(18) "-" P(18), Hud
        H.shown := true
    } else
        Hud.Move(px, py)
}
SetText(ctrl, text) {
    if (ctrl.Text != text)
        ctrl.Text := text
}
InfoLine() {
    mins := (A_TickCount - Stat.start) / 60000
    line := "Bag " Max(0, Round(Stat.pct)) "%  Sold " Stat.bags "  Tokens " Stat.tokens
    if (S["Goal"] = HoneyGoal && Stat.honey)
        line := "Bag " Max(0, Round(Stat.pct)) "%  Honey " ShortHoney(Stat.honey) " / " ShortHoney(S["GoalAmount"])
    left := MinutesLeft(mins)
    return left >= 0 ? line "  Left ~" Dur(left) : line "  " Dur(mins)
}
MinutesLeft(mins) {
    if (S["Goal"] = HoneyGoal)
        return HoneyLeft()
    if Quest.on
        return Quest.eta
    if (S["Goal"] = "Minutes")
        return Max(0, S["GoalAmount"] - mins)
    if (S["Goal"] = "Bags" && Stat.bags > 0)
        return Max(0, mins / Stat.bags * S["GoalAmount"] - mins)
    return -1
}
Dur(m) => m >= 60 ? Floor(m / 60) "h " Format("{:02}", Floor(Mod(m, 60))) "m" : Floor(m) "m"

; ---------------------------------------------------------------- reading the screen
; A filled part of the pollen bar is colorful and an empty part is gray.
Rgb(c) => [(c >> 16) & 255, (c >> 8) & 255, c & 255]
Sat(c) {
    v := Rgb(c)
    return Max(v*) - Min(v*)
}
Diff(c1, c2) {
    a := Rgb(c1), b := Rgb(c2)
    return Max(Abs(a[1] - b[1]), Abs(a[2] - b[2]), Abs(a[3] - b[3]))
}
Calibrate() {
    hwnd := WinExist(S["Target"])
    if (!hwnd || !WinActive(hwnd))
        return Tell("Click into Roblox first, then point at the empty gray part of the Pollen bar and press F7.")
    MouseGetPos &mx, &my
    WinGetClientPos , , &w, , hwnd
    base := PixelGetColor(mx, my)
    if (Sat(base) > 40)
        return Tell("That spot isn't the empty gray part. Empty your bag a bit, point at the gray right side of the Pollen bar and press F7.")
    top := my
    while (top > 0 && my - top < 110 && Diff(PixelGetColor(mx, top - 1), base) < 25)
        top--
    y := top + 2                       ; a row above the numbers
    right := mx
    while (right < w - 1 && Diff(PixelGetColor(right + 1, y), base) < 25)
        right++
    left := mx
    while (left > 0 && (Diff(PixelGetColor(left - 1, y), base) < 25 || Sat(PixelGetColor(left - 1, y)) > 40))
        left--
    if (right - left < 60 || right - left > 900 || my - top >= 110)
        return Tell("I couldn't find the edges of the bar. Point at the middle of its gray part and press F7 again.")
    S["BarLeft"] := left - w // 2, S["BarRight"] := right - w // 2, S["BarY"] := y + 1
    FindBar(), FindOffset()
    SaveSettings()
    ShowSetup()
    Log("Pollen bar set: " left "-" right " y" y ", window " w ", screen " A_ScreenWidth "x" A_ScreenHeight " at " Round(A_ScreenDPI / 0.96) "%, game buttons x" UiSize)
    Tell("Found the pollen bar. It reads " Round(PollenPct()) "% full right now.")
}
; The numbers of your honey at the top, as a row of dots. Only for seeing whether it changes
HoneyLook() {
    UpdateWindow()
    bmp := Grab(windowX + windowWidth // 2 - 241 "|" windowY + offsetY + 16 "|220|28"), out := ""
    loop 9 {
        y := A_Index * 3 - 1
        loop 73
            c := Gdip_GetPixel(bmp, A_Index * 3 - 1, y), out .= (c >> 16 & 255) > 215 && (c >> 16 & 255) - (c & 255) > 50 ? 1 : 0
    }
    Gdip_DisposeImage(bmp)
    return out
}
SameLook(a, b) {
    off := 0
    loop parse a
        off += A_LoopField != SubStr(b, A_Index, 1)
    return off <= 3
}
PollenPct() {
    hwnd := WinExist(S["Target"])
    if (S["BarY"] = "" || !hwnd)
        return -1
    WinGetClientPos , , &w, , hwnd
    WinGetClientPos &x, &y, , , hwnd
    l := S["BarLeft"] + w // 2 + 2, n := S["BarRight"] - S["BarLeft"] - 4
    bmp := GrabReal(x + l, y + S["BarY"], n, 1)
    filled := 0
    loop n
        if (Sat(Gdip_GetPixel(bmp, A_Index - 1, 0) & 0xFFFFFF) > 40)
            filled++
    Gdip_DisposeImage(bmp)
    return Round(filled * 100 / n, 1)
}

; ---------------------------------------------------------------- input
Guard() {
    if !Running
        throw StopRun("stopped")
    if (A_TickCount - Stat.start > S["MaxHours"] * 3600000)
        throw StopRun("Time limit reached")
    if !WinActive(S["Target"])
        PauseUntilBack()
    WatchConnection(), WatchMenu()
    MouseTick()
}
; You clicked something else: let go of everything, then carry on from the same spot when you return.
PauseUntilBack() {
    global PausedMs, TrackTime, Dirs
    going := Dirs, keys := Held.Clone(), hold := WantHold, t0 := A_TickCount
    ReleaseAll()
    BackToGame()
    Sleep 10
    for k in keys {
        if (k = "comma" || k = "period" || k = "space")
            continue                    ; pressing these again would turn or jump twice
        Send "{" KEYMAP[k] " down}"
        Held[k] := true
    }
    if hold
        HoldMouse()
    TrackTime := 0, Dirs := going
    PausedMs += A_TickCount - t0
    global StatusTime := A_TickCount
}
Wait(ms) {
    end := A_TickCount + ms, paused := PausedMs
    loop {
        Guard()
        left := end + PausedMs - paused - A_TickCount
        if (left <= 0)
            return
        Sleep Min(left, 20)
    }
}
KeyDown(k) {
    Guard()
    NoteKey(k " down"), Send("{" KEYMAP[k] " down}")
    Held[k] := true
}
KeyUp(k) {
    NoteKey(k " up")
    Send "{" KEYMAP[k] " up}"
    if Held.Has(k)
        Held.Delete(k)
}
Tap(k, ms := 60) {
    KeyDown(k)
    Wait(ms)
    KeyUp(k)
}
ReleaseAll() {
    Track(0)
    global Dirs := ""
    for k in Held.Clone()
        NoteKey(k " let go"), Send("{" KEYMAP[k] " up}")
    Held.Clear()
    LetGo()
}
; Routes are written as if the camera always faced one way. The real camera can look anywhere:
; these work out which keys go the same way on the map. Headings are in 45 degree steps.
Heading(keys) {
    static names := ["w", "wd", "d", "sd", "s", "sa", "a", "wa"]
    x := (InStr(keys, "d") ? 1 : 0) - (InStr(keys, "a") ? 1 : 0)
    y := (InStr(keys, "w") ? 1 : 0) - (InStr(keys, "s") ? 1 : 0)
    for i, n in names
        if (((InStr(n, "d") ? 1 : 0) - (InStr(n, "a") ? 1 : 0)) = x && ((InStr(n, "w") ? 1 : 0) - (InStr(n, "s") ? 1 : 0)) = y)
            return i - 1
    return -1
}
Steer(keys) {                           ; hold the real keys for a route direction
    static names := ["w", "wd", "d", "sd", "s", "sa", "a", "wa"]
    Track(0)
    global Dirs := keys
    h := keys = "" ? -1 : Heading(keys)
    real := h < 0 ? "" : names[Mod(h + RouteCam - Cam + 16, 8) + 1]
    for k in ["w", "a", "s", "d"] {
        if (InStr(real, k) && !Held.Has(k))
            KeyDown(k)
        else if (!InStr(real, k) && Held.Has(k))
            KeyUp(k)
    }
}
; Go a distance in flower tiles. Long runs turn the camera first, so you run forward and look
; where you're going. Keys shared with the last step stay held, so corners stay smooth.
Move(keys, tiles, look := false) {
    global TurnGoal
    if (Bump && FieldLocked && Here)
        return Unstick()
    if (look && tiles >= 9)
        TurnGoal := Mod(Heading(keys) + RouteCam + 8, 8)    ; look there while running, no stopping
    Steer(keys)
    if (tiles >= 14 && (look = "hop" || (look && HopAll)))
        HopWalk(tiles)
    else
        Walk(tiles)
}
; Turns the camera a notch at a time in the middle of a run, and swaps the keys at the same
; moment so you keep going the same way on the map.
TurnTick() {
    global TurnGoal, Cam
    static key := "", last := 0
    if (A_TickCount - last < 50)
        return
    if (key != "") {
        KeyUp(key), key := "", last := A_TickCount
        return
    }
    if (TurnGoal < 0)
        return
    n := Mod(TurnGoal - Cam + 16, 8)
    if (n = 0) {
        TurnGoal := -1
        return
    }
    key := n <= 4 ? "period" : "comma"
    KeyDown(key), last := A_TickCount
    Cam := Mod(Cam + (n <= 4 ? 1 : 7), 8)
    Steer(Dirs)
}
FinishTurn() {
    while (TurnGoal >= 0)
        TurnTick(), Sleep(5)
    Sleep 55
    TurnTick()
}
Zoom(way) {
    loop 5
        Tap(way, 35), Wait(35)
}
; Tilts the camera. Page Down goes to Roblox's limit of 80 degrees, then every Page Up is 15 back,
; so the angle is always known, even if you moved the camera yourself.
SetTilt(angle) {
    global Tilt
    down := IniRead(INI, "Camera", "down", "lookdown"), up := down = "lookdown" ? "lookup" : "lookdown"
    loop 13                             ; 11 is the whole way, two more in case a press gets lost
        Tap(down, 25), Wait(20)
    loop Round((80 - angle) / 15)
        Tap(up, 25), Wait(20)
    Tilt := angle
}
; On some PCs Page Up and Page Down tilt the camera the other way around, and then it looks up from the floor.
FlipTilt() => IniWrite(IniRead(INI, "Camera", "down", "lookdown") = "lookdown" ? "lookup" : "lookdown", INI, "Camera", "down")
; The higher view for farming. If no grass shows, the keys work the other way around on this PC.
LookFromAbove() {
    global Tilt
    Zoom("zoomout")                     ; keys get lost when the game isn't in front for a moment, and zoomed in it can't see anything
    LookAround(), before := GrassTotal()
    if (Tilt != 50)
        SetTilt(50), Wait(150)
    LookAround()
    if (before > 1.5 && !SeesField()) {     ; we did see the field before tilting, so this looks at the sky or the floor
        FlipTilt(), SetTilt(50), Wait(150)
        if SeesField()
            Log("Tilt keys are the other way around, fixed")
        else
            FlipTilt(), SetTilt(50), Wait(150)
        LookAround()
    }
    if S["Debug"]
        Snapshot("from-above"), Tour.list.Length && Snapshot("above-" StrReplace(Stat.field, " "))
}
GrassTotal() {
    sum := 0
    for way, share in Grass
        sum += share
    return sum
}
; Long runs with the Glider: jump, open it at the top, and close it just before landing. It flies
; at 70 no matter your movespeed, so it beats running until Haste gets really high.
HopWalk(tiles) {
    global LastSpeed
    if (S["Glider"] = "None" || LastSpeed > 60)
        return Walk(tiles)
    left := tiles
    while (left > 13) {
        x0 := PosX, y0 := PosY
        KeyDown("space"), Walk(LastSpeed / 4 * 0.06), KeyUp("space")
        Walk(LastSpeed / 4 * 0.30)
        KeyDown("space"), Sleep(40), KeyUp("space")
        Track(0), normal := LastSpeed, t0 := A_TickCount
        glide := S["Glider"] = "Glider" ? 66 : Max(30, normal)     ; the parachute is only a bit faster than running
        while (A_TickCount - t0 < 430)
            Guard(), TurnTick(), Track(glide), Sleep(5)
        KeyDown("space"), Sleep(30), KeyUp("space")
        Track(glide), LastSpeed := normal
        Walk(LastSpeed / 4 * 0.22)
        left -= Sqrt((PosX - x0) ** 2 + (PosY - y0) ** 2)
    }
    if (left > 0)
        Walk(left)
}
LookToward(dir) {
    n := Mod(dir - Cam + 16, 8)
    global TurnGoal := -1
    if (n = 0)
        return
    Steer("")
    Turn(n > 4 ? n - 8 : n)
}

; ---------------------------------------------------------------- farming patterns
; Sized from the map, so each field gets a pattern that fits it. Every pattern ends
; where it began, so you stay in the field.
PatternSteps(name, place) {
    steps := [], room := 0.42            ; stay around the middle
    if (name = "Sweep") {
        long := Min(9, place.long * room), wide := Min(9, place.wide * room), lanes := Max(2, 2 * Round(wide / 2.6))
        steps.Push(["s", long]), steps.Push(["a", wide])
        loop lanes {
            steps.Push([Mod(A_Index, 2) ? "w" : "s", long * 2])
            steps.Push(["d", wide * 2 / lanes])
        }
        steps.Push(["a", wide]), steps.Push(["w", long])
        return steps
    }
    q := Min(9, place.wide, place.long * 2) * room / 1.9      ; one side of an eight-sided loop
    steps.Push(["s", q / 2])                                ; start low so the 8 is centered
    for dir in ["w", "wd", "d", "sd", "s", "sa", "a", "wa", "w", "wa", "a", "sa", "s", "sd", "d", "wd"]
        steps.Push([dir, q])
    steps.Push(["w", q / 2])
    return steps
}

; ---------------------------------------------------------------- looking at the game
UpdateWindow() {
    global windowX, windowY, windowWidth, windowHeight, RealW, RealH
    try WinGetClientPos &windowX, &windowY, &RealW, &RealH, S["Target"]
    catch
        windowX := windowY := RealW := RealH := 0
    windowWidth := Round(RealW / UiSize), windowHeight := Round(RealH / UiSize)
    return windowWidth
}
FindOffset() {                          ; the game's top bar can sit a little lower
    global offsetY
    FindUiSize()
    offsetY := S["BarY"] != "" ? Max(0, Round((S["BarY"] - 2) / UiSize - 0.9) - 15) : 10
}
SetSpeed() {                            ; split your movespeed into base speed and bonuses
    global base_movespeed, hasty_guard, gifted_hasty
    v := Number(S["Speed"])
    both := Mod(v * 1000, 1265) < 0.00001
    hasty_guard := both || Mod(v * 1000, 1100) < 0.00001
    gifted_hasty := both || Mod(v * 1000, 1150) < 0.00001
    base_movespeed := v / (both ? 1.265 : hasty_guard ? 1.1 : gifted_hasty ? 1.15 : 1)
}
SeesPrompt(name) {                      ; the blue "E" prompt at the top of the screen
    UpdateWindow()
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY "|400|125")
    found := Gdip_ImageSearch(bmp, bitmaps[name], , , , , , 2, , 2) = 1
    Gdip_DisposeImage(bmp)
    return found
}
PromptBlue() {                          ; how much of the prompt area is that blue box (0 to 100)
    UpdateWindow()
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 50 "|400|50")
    hits := 0
    loop 10 {
        y := A_Index * 5 - 3
        loop 40 {
            v := Rgb(Gdip_GetPixel(bmp, A_Index * 10 - 5, y) & 0xFFFFFF)
            if (v[3] > 160 && v[3] - v[1] > 95 && v[3] - v[2] > 55 && v[2] > 90 && v[2] < 172)     ; see-through: over snow it is a lot brighter
                hits++
        }
    }
    Gdip_DisposeImage(bmp)
    return hits / 4
}
AtCannon() {                            ; the ticket shop's door is close by and looks the same, so read what the button says
    static told := ""
    if SeesPrompt("redcannon")
        return true
    if (PromptBlue() <= 20)
        return false
    text := PromptText()
    if (text != told)
        told := text, Log("The button says: " SubStr(text, 1, 60))
    return !(text ~= "i)shop|enter|leave|open|hive|honey|talk|claim|use|donate|collect")
}
PromptText(mode := 0) {
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 40 "|420|75"), text := ""
    try for line in OcrLines(bmp, mode)
        text .= line.text " "
    Gdip_DisposeImage(bmp)
    return text
}
LeaveShop() {                           ; in a shop by accident: only ever press E, that's the way out
    UpdateWindow(), LetGo()
    if (Near(PromptText(), "Leave Shop") > 2 && Near(PromptText(100), "Leave Shop") > 2)
        return false
    Log("In a shop by accident, leaving"), Snapshot("in-shop")
    Steer(""), Tap("e", 100), Wait(1200), ForgetHive()
    return true
}
HiveScore() {                           ; how much hive gold fills the bottom of the screen
    static gold := [0xd28f0c, 0xc08200, 0x916507, 0x845c00, 0xb97e03, 0xaa7400, 0xffb325, 0x694a00, 0xa28645]
    UpdateWindow()
    top := 3 * windowHeight // 4
    bmp := Grab(windowX "|" windowY + top "|" windowWidth "|" windowHeight - top)
    hits := 0
    loop 14 {
        y := Round((A_Index - 0.5) * (windowHeight - top) / 14)
        loop 100 {
            c1 := Gdip_GetPixel(bmp, Round((A_Index - 0.5) * windowWidth / 100), y) & 0xFFFFFF
            for g in gold
                if (Diff(c1, g) <= 5) {
                    hits++
                    break
                }
        }
    }
    Gdip_DisposeImage(bmp)
    return hits
}
; Reads the whole row of boost icons at the top left: each one's color, stack number and time left.
; The bright part of an icon shrinks from the top as its time runs out.
ReadBoosts() {
    static known := Map("F0F0F0", "Melody", "EDDB4C", "Haste+", "FF9A27", "Tabby Love", "00FF00", "Focus")
    UpdateWindow()
    bmp := Grab(windowX "|" windowY + offsetY + 48 "|600|41")
    out := [], row := UiSize = 1 ? 37 : 35
    loop 15 {
        x0 := (A_Index - 1) * 38
        edge := Gdip_GetPixel(bmp, x0 + 1, row) & 0xFFFFFF, same := 0
        for dx in [3, 36]               ; an icon has one flat color along its bottom corners
            if (Diff(Gdip_GetPixel(bmp, x0 + dx, row) & 0xFFFFFF, edge) <= 8)
                same++
        if (same < 2 || Diff(Gdip_GetPixel(bmp, x0 + 1, 40) & 0xFFFFFF, edge) < 20)
            break
        left := 0
        while (left < 38 && Diff(Gdip_GetPixel(bmp, x0 + 1, row - left) & 0xFFFFFF, edge) <= 25)
            left++
        name := ""
        for hex, label_ in known
            if (Diff(Integer("0x" hex), edge) <= 12)
                name := label_
        if IsHaste(bmp, x0)
            name := "Haste"
        if (name = "" && edge && Rgb(edge)[2] > 235 && Rgb(edge)[1] < 190) {     ; flower boosts share a light green back
            v := Rgb(Gdip_GetPixel(bmp, x0 + 19, 31) & 0xFFFFFF)
            name := v[1] > v[3] + 60 ? "Red Boost" : v[3] > v[1] + 60 ? "Blue Boost" : ""
        }
        out.Push({name: name, color: Format("{:06X}", edge), stack: StackNumber(bmp, x0), left: Round(left / 38 * 100)})
    }
    Gdip_DisposeImage(bmp)
    return out
}
; Reads an icon's stack number, like "x5". Digits are bright shapes sealed off by a dark outline,
; so anything bright that touches the edge of the area is background and gets erased.
StackNumber(bmp, x0) {
    static W := 24, HT := 18, shapes := Map(
        1, ".#|##|.#|.#|.#|.#|.#|.#|.#|.#|.#|.#",
        2, "..###..|.######|##...##|......#|.....##|....##.|...##..|.###...|.##....|##.....|#######|#######",
        3, "..###..|.#####.|.#...##|.....##|....###|....###|.....##|......#|......#|##...##|######.|..###..",
        4, "......##.|.....###.|....####.|...##.##.|...##.##.|..##..##.|.##...##.|#########|#########|......##.|......##.|......##.",
        5, "#######|#######|##.....|#####..|######.|.#...##|......#|......#|.....##|....###|######.|####...",
        6, "..###..|..##...|.##....|##.....|#####..|#######|##...##|#.....#|##...##|#######|..###..",
        7, "#######|#######|.....##|.....#.|....##.|....#..|...##..|...##..|..##...|..##...|..#....|.##....",
        8, "..###..|.#####.|##...##|##...##|.##.##.|.#####.|##...##|#.....#|#.....#|##...##|#######|..###..",
        9, "..###..|#######|##...##|#.....#|##...##|#######|..#####|.....##|....##.|...##..|..###..",
        0, "..###..|.#####.|##...##|##...##|#.....#|#.....#|#.....#|#.....#|##...##|##...##|.#####.|..###..")
    static known := Map()
    on := [], key := ""
    ; Read the digit patch in one lock instead of 432 individual pixel calls.
    if Gdip_LockBits(bmp, x0 + 14, 20, W, HT, &stride, &scan, &data, 1)
        return 1
    try {
        loop HT {
            row := scan + (A_Index - 1) * stride, line := []
            loop W {
                v := NumGet(row, (A_Index - 1) * 4, "UInt")
                white := (v & 255) >= 170 && ((v >> 8) & 255) >= 170 && ((v >> 16) & 255) >= 170
                line.Push(white), key .= white
            }
            on.Push(line)
        }
    } finally Gdip_UnlockBits(bmp, &data)
    if known.Has(key)                   ; seen this exact number before, no need to work it out again
        return known[key]
    if (known.Count > 3000)
        known.Clear()
    todo := []
    loop HT
        todo.Push([1, A_Index], [W, A_Index])
    loop W
        todo.Push([A_Index, 1], [A_Index, HT])
    while todo.Length {
        p := todo.Pop(), x := p[1], y := p[2]
        if (x < 1 || y < 1 || x > W || y > HT || !on[y][x])
            continue
        on[y][x] := false
        todo.Push([x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1])
    }
    text := ""
    loop W {
        cx := A_Index
        loop HT {
            if !on[A_Index][cx]
                continue
            x1 := x2 := cx, y1 := y2 := A_Index, dots := Map(), todo := [[cx, A_Index]]
            while todo.Length {
                p := todo.Pop(), x := p[1], y := p[2]
                if (x < 1 || y < 1 || x > W || y > HT || !on[y][x])
                    continue
                on[y][x] := false, dots[x * 100 + y] := true
                x1 := Min(x1, x), x2 := Max(x2, x), y1 := Min(y1, y), y2 := Max(y2, y)
                loop 3 {
                    a := A_Index - 2
                    loop 3
                        todo.Push([x + a, y + A_Index - 2])
                }
            }
            tall := y2 - y1 + 1, wide := x2 - x1 + 1
            if (tall < 10)                  ; the "x" is shorter than the digits
                continue
            best := "", bestOff := 999
            for d, shape in shapes {
                rows := StrSplit(shape, "|"), sw := StrLen(rows[1])
                if (Abs(sw - wide) > 2)
                    continue
                for dx in [0, 1, -1] {
                    off := 0
                    loop Max(tall, rows.Length) {
                        ry := A_Index
                        loop Max(wide, sw) + 1 {
                            want := ry <= rows.Length && SubStr(rows[ry], A_Index, 1) = "#"
                            off += want != dots.Has((x1 + A_Index - 1 + dx) * 100 + y1 + ry - 1)
                        }
                    }
                    if (off < bestOff)
                        best := d, bestOff := off
                }
            }
            if (bestOff <= 26)
                text .= best
        }
    }
    return known[key] := text = "" ? 1 : Integer(text)
}
; Haste and Melody both have a white icon. Melody has a black note near the bottom left.
IsHaste(bmp, x0) {
    if (UiSize != 1) {                  ; resized pictures blur at the edges, so look a few pixels further in
        for up in [0, 1, -1] {
            fits := true
            for spot in [[2, 34, 9], [2, 35, 9], [35, 36, 14], [18, 37, 18]]
                if (Diff(Gdip_GetPixel(bmp, x0 + spot[1], Min(37, spot[2] - up)) & 0xFFFFFF, 0xF0F0F0) > spot[3])
                    fits := false
            if (fits && Max(Rgb(Gdip_GetPixel(bmp, x0 + 9, 31 - up) & 0xFFFFFF)*) > 90)
                return true
        }
        return false
    }
    for spot in [[2, 37], [18, 37], [35, 37], [2, 36]]
        if (Diff(Gdip_GetPixel(bmp, x0 + spot[1], spot[2]) & 0xFFFFFF, 0xF0F0F0) > 6)
            return false
    return Max(Rgb(Gdip_GetPixel(bmp, x0 + 9, 31) & 0xFFFFFF)*) > 90
}
BoostLine() {
    line := ""
    for b in ReadBoosts()
        line .= (line = "" ? "" : ", ") (b.name = "" ? "#" b.color : b.name) " x" b.stack " (" b.left "%)"
    return line = "" ? "none" : line
}
; Keeps the boosts on the card up to date. Only called while standing still, since it takes a moment.
UpdateBoosts() {
    global BoostText, BoostTime
    if (A_TickCount - BoostTime < 3000)
        return
    BoostTime := A_TickCount, line := "", others := 0, DetectMovespeed(&a, &b)
    for x in ReadBoosts()
        if (x.name = "")
            others++
        else
            line .= "  " x.name (x.stack > 1 ? " x" x.stack : "")
    BoostText := line (others ? "  +" others : "")
}
Snapshot(name) {
    if !UpdateWindow()
        return
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    if (name ~= "^(snapshot|esp-)" && ChamLayer && ChamLayer.visible) {      ; F8 also shows the Chams, which the screen reader can't see
        g1 := Gdip_GraphicsFromImage(bmp), DllCall("gdiplus\GdipGetDC", "ptr", g1, "ptr*", &dc1 := 0)
        DllCall("msimg32\AlphaBlend", "ptr", dc1, "int", 0, "int", 0, "int", windowWidth, "int", windowHeight
            , "ptr", ChamLayer.dc, "int", 0, "int", 0, "int", ChamLayer.w, "int", ChamLayer.h, "uint", 0x01FF0000)
        DllCall("gdiplus\GdipReleaseDC", "ptr", g1, "ptr", dc1), Gdip_DeleteGraphics(g1)
    }
    Gdip_SaveBitmapToFile(bmp, A_ScriptDir "\logs\" name ".jpg")
    Gdip_DisposeImage(bmp)
    Log("Saved " name ".jpg")
}

; ---------------------------------------------------------------- danger
; With lots of Haste you cover several flowers during one look at the screen. If the next moment
; could carry you out of the safe part of the field, stop first.
Brake(place, seconds) {
    if (Dirs = "")
        return
    Track(0)
    far := LastSpeed / 4 * SpeedFix * seconds
    x := PosX + ((InStr(Dirs, "d") ? 1 : 0) - (InStr(Dirs, "a") ? 1 : 0)) * far
    y := PosY + ((InStr(Dirs, "w") ? 1 : 0) - (InStr(Dirs, "s") ? 1 : 0)) * far
    if (Abs(x) > place.wide * 0.7 || Abs(y) > place.long * 0.7)
        Steer("")
}
; How much of the field is used for tokens. Smaller when you're fast, and on the mountain, where
; a mistake means a long way down.
Room(place) => (place = PLACES["Mountain Top"] ? 0.70 : 0.74) + (Sight.on ? 0.09 : 0) - Max(0, Min(0.12, (LastSpeed * SpeedFix - 32) / 300)) - (BearNew > 0 ? 0.12 : 0)
; Mountain Top is full of red flowers. None in sight for a while means we're not up there.
WrongField() {
    static none := 0
    if (Stat.field != "Mountain Top")
        return none := 0
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), red := 0
    loop 24 {
        y := Round(windowHeight * (0.41 + A_Index * 0.016))
        loop 60 {
            v := Rgb(Gdip_GetPixel(bmp, Round(windowWidth * (0.15 + A_Index * 0.013)), y) & 0xFFFFFF)
            red += v[1] > 70 && v[1] > v[2] * 2.2 && v[1] > v[3] * 2.2 && Abs(v[2] - v[3]) < 45      ; how red, not how bright: at night everything is half as bright
        }
    }
    Gdip_DisposeImage(bmp)
    none := red < 20 ? none + 1 : 0
    if (none < 6 || OnGrass())          ; standing in a field with grass all around is never "fell off"
        return false
    none := 0
    return FieldFromMessages() != Stat.field        ; the game itself says you're still collecting here
}
; Keeps away from mobs while it keeps farming. Stays on guard the whole time a boss is around;
; for small mobs, only when they get close. Returns true if it moved.
; Thinks 4 moves ahead with the mobs chasing you, and picks the first move of the path that
; keeps the most distance. That makes it circle around instead of backing into a corner.
BestEscape(mobs, place) {
    best := "", bestScore := -1, deep := Hopping ? 2 : 3      ; looking further ahead took so long that the mob was there first
    list := []
    for mob in mobs
        list.Push([PosX + mob.side, PosY + mob.ahead])
    Plan(PosX, PosY, list, 1, 99, "")
    return best

    Plan(x, y, foes, depth, low, first) {
        static ways := [["w", 0, 1], ["wd", 0.707, 0.707], ["d", 1, 0], ["sd", 0.707, -0.707]
            , ["s", 0, -1], ["sa", -0.707, -0.707], ["a", -1, 0], ["wa", -0.707, 0.707]]
        for way in ways {
            if (depth = 1 && EdgeAhead(way[1]))         ; no grass that way: that's the edge, whatever our position says
                continue
            nx := x + way[2] * 1.8, ny := y + way[3] * 1.8
            if (Abs(nx) > place.wide * 0.62 || Abs(ny) > place.long * 0.62) {
                ; already outside the safe part: only allow moves that come back in
                if !(Abs(nx) < Abs(x) || Abs(ny) < Abs(y)) || (Abs(x) <= place.wide * 0.62 && Abs(y) <= place.long * 0.62)
                    continue
            }
            next := [], near := 99
            for foe in foes {
                dx := nx - foe[1], dy := ny - foe[2], d := Max(0.01, Sqrt(dx * dx + dy * dy))
                go := Min(d, 1.3)           ; how far a mob gets while we make one move
                next.Push([foe[1] + dx / d * go, foe[2] + dy / d * go])
                near := Min(near, d - go)
            }
            worst := Min(low, near)
            if (worst + 8 <= bestScore)     ; can't beat the best path any more
                continue
            if (depth = deep) {
                score := worst + near * 0.35 - (Abs(nx) / place.wide + Abs(ny) / place.long) * 0.8
                if (score > bestScore)
                    bestScore := score, best := first = "" ? way[1] : first
            } else
                Plan(nx, ny, next, depth + 1, worst, first = "" ? way[1] : first)
        }
    }
}
; Goes to a spot in the field, measured from its middle. Stops early at the field's edge, and when
; asked to, as soon as a token shows up.
FieldStep() {
    ; The keys stay held while scanning. Shorten the extra walk between scans.
    return FieldLocked ? Min(1.2, Max(0.16, LastSpeed * SpeedFix / 200)) : 1.2
}
GoToSpot(x, y, place, watch := false) {
    fast := 1
    loop 60 {
        Track(0)
        dx := x - PosX, dy := y - PosY, far := Sqrt(dx ** 2 + dy ** 2)
        if (far < Max(0.45, LastSpeed * SpeedFix / 60))
            return true
        if FieldLocked {
            if ((s1 := InSolid(x, y)) && far < s1.r + 1.6)
                return true             ; as close as it gets
            if !CamTime
                return false            ; the camera may have been turned, that comes first
            to := Around(x, y), dx := to[1] - PosX, dy := to[2] - PosY
        }
        keys := TowardKeys(dx, dy)
        if (FieldLocked && Leaving(keys, place)) {
            if Hidden(keys, place)
                Past(keys, place)
            else
                Steer("")
            return false
        }
        Move(keys, Min(FieldStep(), Max(0.3, Abs(dx) > 0.3 && Abs(dy) > 0.3 ? Min(Abs(dx), Abs(dy)) * 1.414 : Max(Abs(dx), Abs(dy)))))
        LookAround()
        if Leaving(keys, place) {
            if (FieldLocked && Hidden(keys, place))
                Past(keys, place)
            else
                FixEdge(keys, place)
            return false
        }
        if Threats().Length
            return false
        if (watch && BestToken(place))
            return false
    }
    return false
}
; No grass that way, but we're nowhere near the end of the field: a giant flower or a rock hides it.
Hidden(keys, place) {
    x := PosX + (InStr(keys, "d") ? 3 : InStr(keys, "a") ? -3 : 0), y := PosY + (InStr(keys, "w") ? 3 : InStr(keys, "s") ? -3 : 0)
    return EdgeAhead(keys) && Abs(x) < place.wide * 0.85 && Abs(y) < place.long * 0.85
}
; Walk past it: to one side, and keep that side for a while. Only where there is grass and room.
Past(keys, place) {
    static way := "", since := 0
    Free(k) => Grass.Has(k) && Grass[k] >= 0.12 && !Leaving(k, place)
    if (A_TickCount - since > 3000 || !Free(way)) {
        sides := InStr(keys, "w") || InStr(keys, "s") ? (PosX > 0 ? ["a", "d"] : ["d", "a"]) : (PosY > 0 ? ["s", "w"] : ["w", "s"])
        sides.Push(TowardKeys(InStr(keys, "a") ? 1 : InStr(keys, "d") ? -1 : 0, InStr(keys, "s") ? 1 : InStr(keys, "w") ? -1 : 0))
        way := "", since := A_TickCount
        for k in sides
            if Free(k) {
                way := k
                break
            }
        if (way = "")
            return Steer("")
    }
    Move(way, 1.3), LookAround()
}
; True if the way we're going would take us out of the safe part of the field.
Leaving(keys, place) {
    ahead := 0.8 + LastSpeed * SpeedFix / 4 * 0.12
    x := PosX + (InStr(keys, "d") ? ahead : InStr(keys, "a") ? -ahead : 0), y := PosY + (InStr(keys, "w") ? ahead : InStr(keys, "s") ? -ahead : 0)
    if ((Abs(x) > place.wide * 0.91 && Abs(x) > Abs(PosX)) || (Abs(y) > place.long * 0.91 && Abs(y) > Abs(PosY)))
        return true
    return EdgeAhead(keys)
}
TowardKeys(dx, dy) {
    keys := Abs(dy) > Max(0.3, Abs(dx) * 0.41) ? (dy > 0 ? "w" : "s") : ""
    return keys (Abs(dx) > Max(0.3, Abs(dy) * 0.41) || keys = "" ? (dx > 0 ? "d" : "a") : "")
}
; There's no grass ahead, so we're really at the edge. Fix our position to match, then step back in.
FixEdge(keys, place) {                  ; too close to the edge: go back toward the middle
    home := TowardKeys(-PosX, -PosY), best := home, most := (Grass.Has(home) ? Grass[home] : 0) + 0.15
    for way, share in Grass             ; go where the grass is, even if that isn't where we expected
        if (share > most)
            best := way, most := share
    if FieldLocked {
        Steer("")
        if (!EdgeAhead(home) && (Abs(PosX) > 1 || Abs(PosY) > 1))
            best := home
        if !EdgeAhead(best)
            Move(best, Min(1, FieldStep() * 2))
        Steer("")
        LookAround()
    } else
        Move(best, 2)
}
; Bright abilities can hide every nearby flower while the distant edges remain visible.
FieldSpanMatches(place) {
    if (!place || LastSee.Length != 4 || Abs(PosX) >= place.wide || Abs(PosY) >= place.long)
        return false
    for i, half in [place.wide, place.long] {
        plus := LastSee[i*2-1], minus := LastSee[i*2]
        if (plus.lines < 5 || minus.lines < (i = 1 ? 5 : 3) || Max(plus.off, minus.off) > 1.5)
            continue
        predicted := i = 1 ? PosX : PosY
        if (Abs(plus.far + minus.far - 2*half) <= 2 && Abs((minus.far-plus.far)/2-predicted) <= 3)
            return true
    }
    return false
}
RecoverField(place) {
    global Here, FieldLocked, Tracks, Target
    ReleaseAll()
    want := Stat.field
    if AtHive()
        throw Died(want)
    Log("Lost grass in " want " at " PollenPct() "%. Checking again")
    Wait(200)
    flowers := SeesField(), said := FieldFromMessages()
    confirmed := flowers && said = want
    if (!confirmed && (said = "" || said = want)) {
        ; Stay still while Relocate checks for a consistent error in the locked position.
        matches := 0
        loop 8 {
            Wait(65), LookAround()
            matches := FieldSpanMatches(place) ? matches + 1 : 0
            if (matches >= 2) {
                Log("Confirmed " want " from both edges at " Round(PosX,1) ", " Round(PosY,1))
                confirmed := true
                break
            }
        }
    }
    if !confirmed {
        Snapshot("lost"), t0 := A_TickCount
        while (A_TickCount - t0 < 4000) {       ; woke up at the hive? The prompt only shows a few seconds later
            if AtHive()
                throw Died(want)
            Wait(200)
        }
        Here := 0, FieldLocked := false
        SetWorld(want, PosX, PosY)
        global RecoverIn := want        ; we never left this field, so don't go guessing which one it is
        try {
            found := FindMyself()
            if (!found && AtHive())
                throw Died(want)
            if (!found || Stat.field != want)
                throw Here && Stat.field != want && !Quest.on ? OtherZone(Stat.field) : StopRun("Can't confirm " want ". Keeping your pollen. Press F2 in the field.")
        } finally {
            FieldLocked := true, RecoverIn := ""
        }
    }
    Steer(""), Tracks := [], Target := 0
    LookAround()
    HoldMouse()
    if !Threats().Length
        GoToSpot(0, 0, place)
    Steer("")
    Status("Back in " want ". Farming")
}
Lost() {
    static count := 0, since := 0, last := 0
    most := 0
    for way, share in Grass
        most := Max(most, share)
    now := A_TickCount
    if (!Grass.Count || most >= 0.12 || OnMap() || MapSure() || Covered() && A_TickCount - Flower.at < 30000 || FieldSpanMatches(Here)) {
        count := 0
        return false
    }
    if (!count || now-last > 3000)
        since := now, count := 0
    last := now
    if (++count < 3 || now-since < 450)
        return false
    count := 0
    return true
}
; The closest token worth getting: inside the field, and not one we just went to.
; Runs to tokens one after another until none are left nearby. Re-aims with a fresh look every step.
GetTokens(place) {
    global Target
    got := Stat.tokens, start := A_TickCount
    LookAround()
    while (A_TickCount - start < 7000) {
        if (Abs(PosX) > place.wide * (Sight.on ? 0.86 : 0.76) || Abs(PosY) > place.long * (Sight.on ? 0.86 : 0.76)) {
            Steer("")
            GoToSpot(0, 0, place)
            Steer("")
            break
        }
        if !(t := BestToken(place))
            break
        Status(t.kind = "Tabby" ? "Tabby Love token!" : t.kind " token")
        Track(0)
        dx := t.x - PosX, dy := t.y - PosY, far := Sqrt(dx * dx + dy * dy)
        if (far < 0.7) {                ; on it. Copies float higher and need a second of standing there
            if (Sight.on && !t.HasProp("again") && (!t.at || A_TickCount - t.at < 450)) {
                t.at := t.at || A_TickCount     ; got it. Straight to the next one, without stopping to check
                if BestToken(place)
                    continue
            }
            t.at := t.at || A_TickCount
            if (A_TickCount - t.at > 250)
                Steer("")
            if (A_TickCount - t.at > (Sight.on ? 1700 : 1100) + Sight.lag)
                t.tries := 9, Target := 0, Sight.on && NoToken(t)   ; still there: not a token after all
            LookAround()
            continue
        }
        if t.at                         ; it was still there after running over it: a copy that floats higher. Stand under it this time
            t.at := 0, t.again := true
        if !CamTime
            break
        to := Around(t.x, t.y), dx := to[1] - PosX, dy := to[2] - PosY, far := Sqrt(dx * dx + dy * dy)
        keys := TowardKeys(dx, dy)
        if Leaving(keys, place) {
            t.tries++
            Hidden(keys, place) ? Past(keys, place) : FixEdge(keys, place)
            break
        }
        Move(keys, Min(FieldStep(), Max(0.25, Abs(dx) > 0.3 && Abs(dy) > 0.3 ? Min(Abs(dx), Abs(dy)) * 1.414 : far)))
        LookAround()
        if (Threats().Length || SellNow || Fleeing || PollenPct() >= SELL_AT) {
            Steer("")
            break
        }
    }
    return Stat.tokens - got || A_TickCount - start > 1500
}
; Sprinklers go down spread out around the middle, as many as yours allows.
; Sprinklers stay where they are until you reset, die, leave, or put them down in another field (every landing in the logs of January 1 and 2).
; So coming back from selling there's nothing to do. Every 30 minutes it does it anyway, to be safe
ForgetSprinklers() {
    Sprinkled.field := "", Sprinkled.spots := []
    global Placed := []
}
KeptSprinklers() {
    if (Sprinkled.field = "" || Sprinkled.field != Stat.field || Sprinkled.kind != S["Sprinkler"] || A_TickCount - Sprinkled.at > 1800000)
        return (ForgetSprinklers(), [])
    kept := []
    for p in Sprinkled.spots
        kept.Push(p.n), Fakes.Push({x: p.x, y: p.y, field: PLACES[Stat.field], at: A_TickCount})
    if kept.Length
        Log("The sprinklers still stand here (" kept.Length "), so straight to farming")
    return kept
}
PlaceSprinklers(place) {                ; false only if this really isn't a field
    global SprinklersDue := false, Placed
    if (Placed.Length && Sprinkled.field != Stat.field)     ; those are somewhere else
        Placed := []
    if !RegExMatch(S["Sprinkler"], "\((\d)\)", &m)
        return true
    ; the game wants more than 8 flowers between two sprinklers, so they go 10.6 apart, along the longer side
    a := 5.3, tall := place.long > place.wide
    if (m[1] = 1)
        spots := [[0, 0]]
    else if (m[1] = 2)
        spots := tall ? [[0, -a], [0, a]] : [[-a, 0], [a, 0]]
    else if (m[1] = 3)
        spots := tall ? [[-4.1, -a], [-4.1, a], [4.3, 0]] : [[-a, -4.1], [a, -4.1], [0, 4.3]]
    else
        spots := [[-a, -a], [a, -a], [a, a], [-a, a]]
    for n, spot in spots {
        if HasValue(Placed, n)          ; stands there already, a mob only interrupted the rest
            continue
        if (Hopping || Threats().Length || Foes.Length && Risky(spot[1], spot[2])) {      ; not now, there's a mob. Farm() does it when it's quiet
            SprinklersDue := true
            return true
        }
        loop 3
            if (GoToSpot(spot[1], spot[2], place) || Threats().Length)
                break
        Steer("")
        Wait(60)
        LookAround()                    ; make sure we really stand there, and didn't slide past it
        if (Abs(PosX - spot[1]) > 0.8 || Abs(PosY - spot[2]) > 0.8)
            GoToSpot(spot[1], spot[2], place), Steer(""), Wait(60)
        if (Threats().Length && (Abs(PosX - spot[1]) > 1.5 || Abs(PosY - spot[2]) > 1.5)) {     ; a mob kept us away from the spot. Later then
            SprinklersDue := true
            return true
        }
        Send S["SprinklerKey"]
        Wait(A_Index < spots.Length ? 700 : 450)
        if (RedMessage() && n > 1) {      ; still too close: a bit further away from the middle, once more
            Log("Sprinkler " A_Index " was too close at x=" Round(PosX, 1) " y=" Round(PosY, 1) ", moving over"), S["Debug"] && Snapshot("too-close")
            GoToSpot(spot[1] * 1.35, spot[2] * 1.35, place), Steer("")
            Wait(700)
            Send S["SprinklerKey"]
            Wait(450)
        } else
            Log("Sprinkler " A_Index " at x=" Round(PosX, 1) " y=" Round(PosY, 1))
        Placed.Push(n)
        if (Sprinkled.field != Stat.field || Sprinkled.kind != S["Sprinkler"])
            Sprinkled.field := Stat.field, Sprinkled.kind := S["Sprinkler"], Sprinkled.spots := [], Sprinkled.at := A_TickCount
        Sprinkled.spots.Push({n: n, x: PosX, y: PosY})
        Fakes.Push({x: PosX, y: PosY, field: Here, at: A_TickCount})        ; a sprinkler looks a bit like a token
    }
    return !RedMessage() || OnGrass() || FixCount >= 2      ; its edges fit, so it is the field
}
; Fields where
; you keep dying get a 10 minute break too.
; The field to farm right now. It's always the one you picked, unless
; you died there twice in the last minutes.
FieldNow() {
    field := Quest.on ? Quest.field : MyField()
    if (AvoidUntil.Has(field) && A_TickCount < AvoidUntil[field])
        return SAFE_FIELD
    return field
}
MyField() => Tour.list.Length ? Tour.list[Tour.at] : ZoneField != "" ? ZoneField : TurnField()
class Died extends Error {              ; woke up at the hive: just go again
}
NoteDeath(field) {
    global ViewKnown := false           ; the camera can turn while you wake up
    ForgetSprinklers()
    if !Deaths.Has(field)
        Deaths[field] := []
    Deaths[field].Push(A_TickCount)
    Mistake("died"), Log("Died in " field), Snapshot("died")
    n := Deaths[field].Length
    if (n >= 2 && A_TickCount - Deaths[field][n - 1] < 600000) {
        AvoidUntil[field] := A_TickCount + 600000
        Log("Too dangerous in " field ", staying away for 10 minutes")
    }
}

; ---------------------------------------------------------------- getting around
Turn(clicks) {
    global Cam
    loop Abs(clicks) {
        Tap(clicks > 0 ? "period" : "comma", 55), Wait(45)
        Cam := Mod(Cam + (clicks > 0 ? 1 : 7), 8)
    }
}
; Runs right along the hives and watches where the picture stops moving: that's the ramp. Only a hint for which hive is yours, because a bump
; on the way makes it too short
RunAndWatch(far) {
    last := [], tiles := 0, moving := 0
    while (tiles < far) {
        Walk(0.6), tiles += 0.6
        bmp := Grab(windowX + windowWidth // 5 "|" windowY + windowHeight // 5 "|" windowWidth * 3 // 5 "|" windowHeight // 2)
        now := [], moved := 0
        loop 120
            now.Push(Gdip_GetPixel(bmp, Mod(A_Index * 97, windowWidth * 3 // 5), Mod(A_Index * 61, windowHeight // 2)) & 0xFFFFFF)
        Gdip_DisposeImage(bmp)
        if last.Length
            loop 120
                moved += Diff(now[A_Index], last[A_Index]) > 14
        if (moved >= 14 || !last.Length)
            moving := tiles
        last := now
    }
    return moving
}
ForgetHive() {
    global HiveTiles := 0
    IniWrite "", INI, "Hive", "game"
}
GoToRamp() {
    global RouteCam := 0, TurnGoal
    n := OwnsHive() ? IniRead(INI, "Hive", "slot", 0) : 0
    ; Up to the wall at your own hive, a bit back, and then right until the ramp stops it. That far out it runs past the gaps between the hives,
    ; and it doesn't matter how far it is. Along the wall, or going to the wall too early, it got wedged in a gap next to somebody's hive
    far := HIVE_GAP * ((IsInteger(n) && n >= 1 && n <= 6 ? n : 6) - 1)
    Move("w", 8), Move("s", 2.3)
    TurnGoal := Mod(Heading("d") + RouteCam + 8, 8)
    Steer("d")
    if (IsInteger(n) && n >= 1 && n <= 6 || HiveHint.id = GameId())
        Walk(far * 1.25 + 6)
    else {
        tiles := RunAndWatch(far * 1.25 + 6)
        if (tiles > 3 && tiles < 54)
            global HiveHint := {id: GameId(), n: SlotAt(tiles - 5.5), sure: 0}
        Log("The ramp is " Round(tiles, 1) " tiles away" (HiveHint.n ? ", so your hive could be number " HiveHint.n : ""))
    }
    Steer("w"), Walk(6), Steer("d"), Walk(5)
    FinishTurn()
    Zoom("zoomout")                     ; clear of the hives, so zoom out for a better view
    Steer("")
    if S["Debug"]
        Snapshot("ramp")
}
SettleOnCannon() {                      ; make sure we didn't run past it
    loop 6 {
        Wait(300)
        if AtCannon()
            return true
        Move("a", 1.5), Steer("")
    }
    return false
}
; Picks the fastest way: fly from the red cannon when that beats walking. If a flight ever
; misses its field, that field is remembered and walked from then on.
FollowRoute(field, way := "") {
    CheckSpeed()
    global FlewTo := ""
    if (way = "")
        way := PickWay(field)
    global CameBy := way
    fly := way = "fly"
    if fly {
        GoToRamp(), fly := GetInCannon()
        if !fly {                       ; once more, out of whatever it's stuck in
            Log("Backing out and trying the cannon again")
            Move("s", 6), Move("a", 5), GoToRamp(), fly := GetInCannon()
        }
        if (!fly) {
            Snapshot("no-cannon")
            return false
        }
    }
    if fly {
        Status("Flying to " field)
        FlewTo := field
        RunSteps(FLIGHTS[field])
    } else {
        global HopAll := way = "glide"
        GoToRamp()
        RunSteps(PLACES[field].path)
        HopAll := false
    }
    FinishTurn()
    Steer("")
    LookToward(RouteCam)
    return true
}
; The fastest way that is known to work. Untested ways get an estimate from their route.
PickWay(field) {
    ways := []
    if (S["Travel"] = "Smart" && FLIGHTS.Has(field) && CanFly(field))
        ways.Push("fly")
    if (S["Travel"] = "Smart" && S["Glider"] != "None")
        ways.Push("glide")
    ways.Push("walk")
    walk := 5                           ; seconds, from the hive to the ramp included
    for step in PLACES[field].path
        if RegExMatch(step, "^(?:go|[wasd]+) ([\d.]+)$", &m)
            walk += m[1] * 4 / S["Speed"]
    best := "", bestTime := 999, line := ""
    for w1 in ways {
        time := Trip(field, w1)
        if (time = "missed")
            continue
        if !IsNumber(time) {            ; not tested yet: estimate it from the route
            time := w1 = "walk" ? walk : w1 = "glide" ? walk * (S["Glider"] = "Glider" ? 0.75 : 0.98) : 13
            if (w1 = "fly")
                for step in FLIGHTS[field]
                    if RegExMatch(step, "^wait (\d+)$", &m)
                        time += m[1] / 1000
        }
        line .= "  " w1 " " Round(time) "s"
        if (w1 = "fly")                 ; the cannon always comes first
            time := 0
        if (time < bestTime)
            best := w1, bestTime := time
    }
    Log(field ":" line)
    return best = "" ? "walk" : best
}
Trip(field, way, set := "") {
    if (set = "")
        return IniRead(INI, "Ways", field " " way, "")
    IniWrite set, INI, "Ways", field " " way
}
; One bad landing can be lag. Two in a row means the way is no good.
Missed(field, way) {
    n := Integer(IniRead(INI, "Misses", field " " way, 0)) + 1
    IniWrite n, INI, "Misses", field " " way
    if (n >= 2)
        Trip(field, way, "missed"), Log("Two misses in a row, so no more " way " to " field)
}
; Did we really land in the field? First: grass almost all around. Then the game's own word:
; placing a sprinkler outside a field gives a red message.
SeesField() {
    loop 3 {
        LookAround(), good := 0
        for way, share in Grass
            good += share >= 0.15
        if (good >= 5)                  ; the sprinkler check after this is the strict one
            return true
        Wait(250)
    }
    return false
}
RedMessage() {
    UpdateWindow()
    bmp := Grab(windowX + windowWidth - 330 "|" windowY + windowHeight - 220 "|316|200"), rows := 0
    loop 50 {
        y := A_Index * 4 - 4, red := 0
        loop 39 {
            v := Rgb(Gdip_GetPixel(bmp, A_Index * 8 - 8, y) & 0xFFFFFF)
            red += v[1] > 165 && v[1] < 230 && v[2] < 62 && v[3] < 68
        }
        rows += red >= 20               ; a solid red strip. Red flowers never fill a whole row
    }
    Gdip_DisposeImage(bmp)
    return rows >= 2
}
; Messages like "+773 Honey (from Mountain Top Field)" say which field you're in. Returns "" if there are none.
FieldFromMessages() {
    UpdateWindow()
    bmp := Grab(windowX + windowWidth - 360 "|" windowY + windowHeight - 180 "|350|160"), text := ""
    try for line in OcrLines(bmp, 0)
        if (Near(line.text, "from") <= 1)
            text .= line.text " "
    Gdip_DisposeImage(bmp)
    for f in FIELDS
        if (Near(text, f " " (f = "Pineapple" || f = "Pumpkin" ? "Patch" : f = "Pine Tree" ? "Forest" : "Field")) <= 2)
            return f
    return ""
}
; Checks the arrival, puts the sprinklers down, and remembers a way that missed so it isn't used again.
Arrive(way) {
    global Here := 0, FixCount := -1, SpeedFix := SpeedFixes[OnBear], PosX, PosY, NameTime, Fleeing := 0, Blooms := [], Placed := KeptSprinklers()
    WatchPage(true), ok := SeesField(), walked := false
    loop 3                              ; a flash or a cloud of honey can cover the whole screen for a few seconds
        if !ok
            Wait(600), ok := SeesField()
    if (!ok && PageOpen)                ; the speed page is still open and the wheel zoomed the camera in instead. That's no miss
        ClosePage(), LookFromAbove(), ok := SeesField()
    if !ok {                            ; landed next to it: walk over instead of starting again
        Mistake("no flowers after " way), Snapshot("landed-" StrReplace(Stat.field, " ", "-") "-" way)
        ok := !LeaveShop() && WalkToGrass(), walked := ok
    }
    if ok {
        global Tracks := [], Target := 0
        if PageOpen
            ClosePage()
        CloseInventory()
        LookFromAbove()
        PosX := PosY := 0, Here := PLACES[Stat.field]
        loop 4
            LookAround(), Wait(40)
        loop 25                         ; no edge in sight, like in fog: don't walk off on a guess
            if (FixCount < 1)
                LookAround(), Wait(60)
        global DirAt := -99999, NoWayHome := false
        Log("Landed at x=" Round(PosX, 1) " y=" Round(PosY, 1) ", " FixCount " edge readings" (walked ? ", after walking over" : ""))
        EnvPlace("Landed")
        Dodge(Here)
        loop 3
            if GoToSpot(0, 0, Here)
                break
        if (GoToSpot(0, 0, Here) && Abs(PosX) < 1.5 && Abs(PosY) < 1.5)
            Steer(""), Wait(80), SaveView(Stat.field)       ; remember how it looks from here
        global CamTime := A_TickCount
        ; now we're in the middle, so the sprinklers go around it
        if (S["SprinklerKey"] != "" && S["SprinklerKey"] != "0" && S["Sprinkler"] != "None") {
            ok := PlaceSprinklers(Here)
        }
    }
    if ok
        IniWrite 0, INI, "Misses", Stat.field " " way
    else {
        Here := 0
        Snapshot("missed-" StrReplace(Stat.field, " ", "-") "-" way)
        Missed(Stat.field, way)
        Status("Missed " Stat.field ". Trying again")
    }
    return ok
}
; Right next to a field: walks over into it. Only when it really sees flowers, and only for a few seconds. Otherwise a reset or joining again is
; quicker than walking around (Noah's rule)
WalkToGrass() {
    LookAround()
    if SeesField()
        return true
    if !FlowersInSight() {
        found := false
        loop 3 {                        ; maybe they're to the side or behind
            Turn(2), Wait(200)
            global RouteCam := Cam
            if (found := FlowersInSight())
                break
        }
        if (!found && PollenPct() >= 25) {      ; a real bag is worth walking around for: a bit in every direction until there are flowers
            Status("Looking for flowers, so the bag gets home"), t1 := A_TickCount
            loop 8 {
                if (A_TickCount - t1 > 30000)
                    break
                Steer("w"), Tap("space", 60), Walk(A_Index > 4 ? 16 : 9), Steer(""), Wait(200)
                if (found := FlowersInSight())
                    break
                Turn(2), Wait(200)
                global RouteCam := Cam
            }
        }
        if !found
            return (Log("No flowers in sight, so no walking around"), false)
    }
    Status("Flowers right here. Walking over")
    t0 := A_TickCount
    loop 8 {
        LookAround()
        if SeesField()
            return true
        if (!Patch || A_TickCount - t0 > 6000 || !FlowersInSight())
            break
        Steer(TowardKeys(Patch.side, Patch.ahead))
        if (A_Index > 2)                ; not there yet: a small step or a log is in the way
            Tap("space", 60)
        Walk(Min(4, Patch.dist + 1)), Steer("")
    }
    return SeesField()
}
; The flight times are for the Glider. The Parachute is slower and would land short.
CanFly(field) {
    if (S["Glider"] = "Glider")
        return true
    for step in FLIGHTS[field]
        if (step = "glide")
            return false
    return true
}
; From the ramp: hop up and keep going right until the cannon's prompt shows.
GetInCannon() {
    loop 3 {                            ; stopped by something on the way? Then the first hop only got us past that, so hop again at the ramp
        Steer("d"), Tap("space", 100)
        Walk(2), Steer("wd"), Walk(1.5), Steer("d")
        t0 := A_TickCount, found := false, limit := A_Index = 1 ? 9000 : 5000
        while (!found && A_TickCount - t0 < limit)
            Wait(10), found := AtCannon()
        Steer("")
        if (found && SettleOnCannon()) {
            if (A_Index > 1)
                Log("Reached the cannon on try " A_Index), ForgetHive()     ; that distance was wrong
            return true
        }
    }
    ForgetHive()
    Snapshot("no-cannon")
    Log("Couldn't find the cannon")
    return false
}
; Every tenth of a second in the air is about 7 flowers, so flights run on an exact clock: each
; wait counts from the launch, and small delays never add up.
Clock() {
    static freq := 0, init := DllCall("QueryPerformanceFrequency", "Int64*", &freq)
    DllCall("QueryPerformanceCounter", "Int64*", &now := 0)
    return now / freq * 1000
}
WaitUntil(due) {
    while ((left := due - Clock()) > 0) {
        Guard()
        if (left > 17)
            Sleep 1
    }
}
RunSteps(list) {
    static floor1 := 0
    global RouteCam, FlyDue, InAir, TurnLost
    FlyDue := 0
    for i, step in list {
        part := StrSplit(step, " "), n := part.Length > 1 ? part[2] : 0, NoteStep(step)
        if (!FlyDue && part[1] ~= "^(down|jump|wait|fire|glide|fly)$")
            FinishTurn()
        if (InAir && !(part[1] ~= "^(fly|steer)$"))     ; close the glider. Landed already? Then it's only a little hop
            Tap("space", 30), InAir := false
        switch part[1] {
            case "turn":
                RouteCam := Mod(RouteCam + Integer(n) + 8, 8)
                if (list[list.Length] ~= "^(s 2\.7|hive \d)$")        ; the way home: look at the hives the whole way. Turning while running costs ground every time
                    hits := MenuHits, LookToward(RouteCam), WatchMenu(true)
                if (i = 1 && MenuHits != (hits ?? MenuHits))
                    return TurnLost := true
            case "down": Steer(Dirs n)
            case "up": Steer(RegExReplace(Dirs, "[" n "]"))
            case "go": Walk(Number(n))
            case "jump": Tap("space", Integer(n))
            case "wait":
                if FlyDue
                    FlyDue += Integer(n), WaitUntil(FlyDue)
                else
                    Wait(Integer(n))
            case "fire":
                KeyDown("e"), FlyDue := Clock() + 100
                Steer(n ? n : ""), WaitUntil(FlyDue), KeyUp("e")
            case "wall", "row": continue
            case "slide": Steer(part[2]), Walk(Number(part[3])), Steer("")       ; pushing along a wall on purpose
            case "hopto": Steer(part[2]), Tap("space", 60), Walk(Number(part[3])), Steer("")
            case "hive":
                if !HiveFrom(Integer(n)) {
                    global RouteMissed := true
                    return
                }
            case "blue", "yellow":
                if !ShotHome(part[1]) {
                    global RouteMissed := true
                    return
                }
            case "floor":               ; two looks, a snowman or a bee can hide a lot of it
                FinishTurn(), Wait(250), floor1 := RedFloor(), Wait(400), floor1 := Max(floor1, RedFloor())
                Log("Red floor " floor1 "%" (floor1 >= 18 ? ", so through the arch" : ""))
                continue
            case "red", "snow":
                if ((part[1] = "red") = (floor1 >= 18))
                    RunSteps(StrSplit(SubStr(step, StrLen(part[1]) + 2), ","))
                continue
            case "via": return ViaField(part[2], Number(part[3]), Number(part[4]))
            case "cannon":              ; the yellow one by Pineapple and Stump. Only fires when its button shows, so look for the spot
                if !YellowCannon() {
                    global RouteMissed := true
                    return
                }
            case "cannonfly":
                if !YellowCannon(true) {
                    global RouteMissed := true
                    return
                }
                Steer("w")
                loop 2
                    KeyDown("space"), Sleep(190), KeyUp("space"), Sleep(190)
                Wait(Integer(n)), Tap("space", 90), Wait(500), Steer("")
            case "run": Move(part[2], Number(part[3]))      ; on foot. Gliding would go too far or up on a ledge
            case "portal":
                if !UsePortal() {
                    global RouteMissed := true
                    return
                }
            case "glide": KeyDown("space"), Sleep(1), KeyUp("space"), Sleep(1), KeyDown("space"), Sleep(1), KeyUp("space")
            case "ramp": UpTheRamp(part[2], Number(part[3]))    ; uphill you walk slower, so not by counting but until the red floor ends
            case "fly": TakeOff(part[2], Integer(part[3]))      ; jump off, open the glider and hold that way, in ms
            case "steer": Airborne(part[2], Integer(part[3]))
            case "drop": KeyDown("space"), Sleep(1), KeyUp("space")
            default:
                if (step = "s 2.7" && i = list.Length && AtHive() && OnPad())      ; already standing on our own pad
                    continue
                if (i = list.Length - 2 && step = "s 1.5" && !UpToWall()) {
                    global RouteMissed := true
                    return
                }
                if (i = list.Length - 1 && step = "d 35" && list[i + 1] = "s 2.7") {
                    if AlongHives(35)
                        return
                    continue
                }
                Move(part[1], Number(n), list[list.Length] ~= "^(s 2\.7|hive \d)$" && !HopAll ? false : i = 1 && part[1] = "sa" && list[list.Length] != "s 2.7" ? "hop" : true)    ; hop only across the open plaza
        }
        if (Tour.list.Length && !FlyDue && Dirs != "")
            Snapshot("step-" StrReplace(Stat.field, " ") "-" Format("{:02}", i) "-" StrReplace(step, " "))
    }
}
; Up the red ramp from Rose, with the camera toward the hives. The floor we're walking onto shows right below the bear: red until the top.
UpTheRamp(keys, most) {
    seen := 0, gone := 0, none := 0
    Steer(keys)
    while (gone < most) {
        Walk(0.5), gone += 0.5, red := RedAhead()
        if (red >= 45)
            seen++, none := 0
        else if (gone > 30 && seen >= 6 && red < 15 && ++none >= 2)
            break
    }
    Log("The red ramp ended after " Round(gone, 1) " tiles by my count" (gone >= most ? ", but I never saw the end" : ""))
}
RedAhead() {
    UpdateWindow(), w := windowWidth * 12 // 100, h := Max(8, windowHeight * 5 // 100), hits := 0
    bmp := Grab(windowX + windowWidth * 44 // 100 "|" windowY + windowHeight * 56 // 100 "|" w "|" h)
    loop 120 {
        v := Rgb(Gdip_GetPixel(bmp, Mod(A_Index * 37, w), Mod(A_Index * 13, h)) & 0xFFFFFF)
        hits += v[1] > 35 && v[1] > v[2] * 2.2 && v[1] > v[3] * 2.2
    }
    Gdip_DisposeImage(bmp)
    return Round(hits / 1.2)
}
; Gliding home. The map says where to jump off, which way to fly and for how long, so this runs on the exact clock.
TakeOff(keys, ms) {
    global InAir := true
    Steer(keys), t0 := Clock(), KeyDown("space"), run := LastSpeed ? LastSpeed : 30
    for due in [60, 360, 400] {
        while (Clock() - t0 < due)
            Guard(), Track(run), Sleep(1)
        if (due = 360)
            KeyDown("space")
        else
            KeyUp("space")
    }
    Airborne(keys, ms, t0), LastSpeed1(run)
}
Airborne(keys, ms, t0 := 0) {
    if !t0
        t0 := Clock()
    if (keys != Dirs)
        Steer(keys)
    run := LastSpeed
    while (Clock() - t0 < ms)
        Guard(), Track(GLIDESPEED), Sleep(1)
    Track(GLIDESPEED)
}
LastSpeed1(speed) {
    global LastSpeed := speed
}
; The portal shows a blue button when you're at it. No button means we aren't there, and walking on blind would only get us lost
UsePortal() {
    for way in ["", "a 1.5", "d 3", "d 1.5", "a 3", "w 2", "s 4"] {
        if (way != "")
            part := StrSplit(way, " "), Move(part[1], Number(part[2]))
        Steer("")
        loop A_Index = 1 ? 5 : 2 {
            Wait(180)
            if (PromptBlue() >= 20)
                continue
            text := PromptText() PromptText(100)
            if !(text ~= "i)port|enter|rta|ter the")       ; in a blue room everything looks like a button
                break
            Tap("e", 60), Wait(1500)
            return true
        }
    }
    Log("Not at the portal"), Snapshot("no-portal")
    return false
}
EndsAtRamp() => HOMES.Has(Stat.field) && (home := HomeWay(Stat.field))[home.Length] = "s 2.7" && home[home.Length - 1] ~= "^d \d"
; The way home ends up against the wall of hives. A bump on the way can leave you short of it, so go on until nothing moves anymore
UpToWall() {
    FinishTurn(), was := ViewPoints(), more := 0
    while (more < 45) {
        Steer("w"), Walk(3), more += 3, now := ViewPoints()
        if (ViewChange(was, now) < 38)
            break
        was := now
    }
    Steer("")
    if (more > 3)
        Log("The hives were " more - 3 " tiles further")
    Log("On the map: " Round(WX) ", " Round(WZ) ". The hives are at " HIVE_Z)
    if HivesInSight()
        return true
    Move("s", 5), Steer(""), Wait(300)  ; tight against the wall the camera gets pushed in and sees nothing at all
    if HivesInSight()
        return (Move("w", 5), Steer(""), true)
    Log("No hives here, so I'm somewhere else"), Snapshot("no-hives")
    return false
}
; The wall of hives is gold, and close by it fills the picture. Fields stay under 10
HivesInSight() {
    loop 3 {
        if (WallShare() >= 9 || PromptBlue() > 20)
            return true
        Wait(200)
    }
    return false
}
; To the right along the hives until the ramp stops you. Walking up to the wall can end in the gap between two hives, and then
; you run against the side of one. So look every few tiles: nothing moved means step back and go on. Returns true when it already stepped back.
AlongHives(far) {
    FinishTurn(), was := ViewPoints(), gone := 0, out := false
    while (gone < far) {
        Steer("d"), Walk(3), gone += 3, now := ViewPoints()
        if (ViewChange(was, now) < 38) {
            if out
                break
            Log("Stopped after " gone " tiles along the hives. Stepping back")
            Move("s", 2.7), out := true, now := ViewPoints()
        }
        was := now
    }
    Steer("")
    if Tour.list.Length
        Snapshot("step-" StrReplace(Stat.field, " ") "-along")
    return out
}
; The picture as 300 points, and how many percent of them are different in another one
ViewPoints() {
    UpdateWindow(), points := []
    bmp := Grab(windowX + windowWidth // 5 "|" windowY + windowHeight // 6 "|" windowWidth * 7 // 10 "|" windowHeight // 2)
    w := windowWidth * 7 // 10, h := windowHeight // 2
    loop 300
        points.Push(Gdip_GetPixel(bmp, Mod(A_Index * 97, w), Mod(A_Index * 61, h)) & 0xFFFFFF)
    Gdip_DisposeImage(bmp)
    return points
}
ViewChange(was, now) {
    hits := 0
    for i, c in was
        a := Rgb(c), b := Rgb(now[i]), hits += Abs(a[1] - b[1]) + Abs(a[2] - b[2]) + Abs(a[3] - b[3]) > 42
    return hits // 3
}
YellowCannon(quick := false) {
    Steer(""), Wait(1200)
    for way in ["", "a 0.8", "a 0.8", "d 2.4", "d 0.8", "a 1.6", "w 0.8", "w 0.8", "s 2.4", "s 0.8"] {
        if (way != "")
            part := StrSplit(way, " "), Move(part[1], Number(part[2])), Steer(""), Wait(250)
        if Tour.list.Length
            Snapshot("cannon-" Format("{:02}", A_Index)), Log("Cannon spot " A_Index ": blue " PromptBlue())
        if (PromptBlue() < 20)
            continue
        text := PromptText() PromptText(100)
        Log("The button here says: " SubStr(text, 1, 60) " (try " A_Index ")")
        if (text ~= "i)shop|enter|leave|open|hive|honey|talk|claim|donate|collect")
            continue
        IniWrite Round(WX, 1) "," Round(WZ, 1), INI, "Map", "yellow cannon"
        Log("Yellow cannon at " Round(WX) ", " Round(WZ) " on the map")
        Tap("e", quick ? 15 : 100)
        if !quick
            Wait(3000)
        return true
    }
    ; The map knows where it was last time
    static tried := 0
    at := StrSplit(IniRead(INI, "Map", "yellow cannon", ""), ",")
    if (at.Length = 2 && WorldKnown && A_TickCount - tried > 20000) {
        tried := A_TickCount, dx := Number(at[1]) - WX, dz := Number(at[2]) - WZ
        Log("The cannon should be " Round(dx) ", " Round(dz) " from here")
        if (Abs(dx) + Abs(dz) > 1 && Abs(dx) + Abs(dz) < 30) {
            LookToward(0), was := RouteCam
            global RouteCam := 0
            if (Abs(dx) > 0.5)
                Move(dx > 0 ? "d" : "a", Abs(dx))
            if (Abs(dz) > 0.5)
                Move(dz > 0 ? "w" : "s", Abs(dz))
            RouteCam := was
            return YellowCannon(quick)
        }
    }
    Log("Didn't find the yellow cannon's button"), Snapshot("no-yellow-cannon")
    return false
}
; How much of the ground around you is that dark red floor?
RedFloor() {
    UpdateWindow(), hits := 0
    x0 := windowWidth // 6, y0 := windowHeight // 2, w := windowWidth * 2 // 3, h := windowHeight * 3 // 10
    bmp := Grab(windowX + x0 "|" windowY + y0 "|" w "|" h)
    loop 400 {
        v := Rgb(Gdip_GetPixel(bmp, Mod(A_Index * 97, w), Mod(A_Index * 61, h)) & 0xFFFFFF)
        hits += v[1] > 35 && v[1] > v[2] * 2.2 && v[1] > v[3] * 2.2
    }
    Gdip_DisposeImage(bmp)
    return Round(hits / 4)
}
; Halfway checkpoint: a long blind run adds up small mistakes, and the edges of a field on the way take them out again.
ViaField(name, x, y) {
    global RouteCam, Here, PosX, PosY, FixCount, Tracks := [], Target := 0
    FinishTurn(), Steer("")
    RouteCam := FieldCam(name), LookToward(RouteCam), LookFromAbove()
    if (!SeesField() && !WalkToGrass())
        return Log("Passing " name ": no flowers here")
    was := Stat.field, Stat.field := name
    try {
        PosX := x, PosY := y, FixCount := -1, Here := PLACES[name]
        loop 4
            LookAround(), Wait(40)
        loop 4
            if GoToSpot(0, 0, Here)
                break
        Steer("")
        Log("Passing " name " at " Round(PosX, 1) ", " Round(PosY, 1) ", " FixCount " edge readings")
        Here := 0
        RunSteps(HOMES[name])
    } finally
        Stat.field := was, Here := 0
}
Prepare() {
    if !Speed_OK()
        S["Speed"] := 28                ; a first guess, the real one gets read from the game
    if !FocusRoblox()
        return false
    if !FindBar() {
        Tell("I can't find your pollen bar. Point at its empty gray part in Roblox and press F7.")
        return false
    }
    SetSpeed(), FindOffset(), UpdateWindow()
    return true
}
RunOnce(title, action) {
    global Running
    if (Running || !Prepare())
        return
    Running := true, Stat.start := A_TickCount, Stat.field := title, Stat.bags := 0
    HideMenu()
    try action()
    catch StopRun as e                  ; you pressed Stop, no need to tell you that
        (e.Message = "stopped" ? Log(title " stopped") : Tell(e.Message))
    catch Error as e
        Tell("Something went wrong. " e.Message)
    ReleaseAll()
    Running := false
    ShowMenu()
}
TestRoute() => RunOnce("Going to " S["Field"], TestSteps)
TestSteps() {
    if (PollenPct() >= 1)
        return Tell("Sell your pollen first. Going there starts with a reset, and that empties your bag.")
    ResetToHive()
    Status("Running to " S["Field"])
    if (!FollowRoute(S["Field"]) || !Arrive(CameBy))
        return Tell("Missed " S["Field"] " this time. Try again.")
    Snapshot("arrived-" S["Field"])
    Tell("Made it! This should be the middle of " S["Field"] ".")
}
; ---------------------------------------------------------------- the main loop
FocusRoblox() {
    if !WinExist(S["Target"]) {
        Tell("I can't find Roblox. Open Bee Swarm Simulator first.")
        return false
    }
    ; Started again by itself, like after an update? Then nobody is there to click, so keep trying for ten minutes. F3 ends it.
    ; It once gave up after 3 seconds, because another window was in front, and stood still from then on
    static alone := A_Args.Length && A_Args[1] = "/start"
    t0 := A_TickCount, long1 := alone ? 600000 : 3000, alone := false
    loop {
        try WinActivate S["Target"]
        if WinWaitActive(S["Target"], , 3)
            return true
        if (A_Index = 1 && long1 > 3000)
            Log("Another window is in front of Roblox, trying again until it works")
    } until (A_TickCount - t0 >= long1 || StopAt >= BusySince || !WinExist(S["Target"]))
    Tell("I couldn't switch to Roblox. Click into it and try again.")
    return false
}
Speed_OK() => IsNumber(S["Speed"]) && S["Speed"] >= 10 && S["Speed"] <= 150
StartMacro(here1 := false) {             ; here1: start in the zone you're standing in
    global Starting, BusySince
    static busy := false                ; a second press while it's still starting would make two runs on top of each other
    if busy
        return
    busy := true, Starting := true, BusySince := A_TickCount
    try StartRun(here1)
    catch Error as e {                  ; outside of the farming loop, so nothing caught it there
        LogError(e)
        ReleaseAll()
        if (Running && S["Night"] = "On" && MayRestart())
            Restart(true)
        else if Running
            StopMacro("Something went wrong. " e.Message)
    } finally
        busy := Starting := false
}
; An error in a timer or a key. It gets written down, that one timer ends, and the run goes on. No window, nothing to click.
NoPopup(e, mode) {
    try LogError(e)
    return 1
}
LogError(e) {
    static last := "", count := 0
    text := Type(e) ": " (HasProp(e, "Message") ? e.Message " " e.Extra " in " e.What ", " RegExReplace(e.File, ".*\\") " line " e.Line : String(e))
    count := text = last ? count + 1 : 1
    if (text != last || count <= 3)     ; the same one 25 times a second doesn't have to fill the log
        Log("Error! " text)
    last := text
}
; Starting over after an error, but not over and over.
MayRestart() {
    list := StrSplit(IniRead(INI, "App", "crashes", ""), ","), now := DateDiff(A_Now, 20260101000000, "Seconds"), text := now, recent := 0
    for t in list
        if (IsNumber(t) && now - t < 1200)
            text .= "," t, recent++
    IniWrite text, INI, "App", "crashes"
    return recent < 5
}
StartRun(here1) {
    global Running, Starting
    if Running
        return
    StopEdit(), ForgetSprinklers()
    if (!IsNumber(S["MaxHours"]) || S["MaxHours"] <= 0)
        return Tell("Set a stop time in hours, like 8.")
    if ((S["Goal"] = "Minutes" || S["Goal"] = "Bags") && (!IsNumber(S["GoalAmount"]) || S["GoalAmount"] <= 0))
        return Tell("Set a goal number above 0.")
    if !Prepare()
        return
    HideMenu()
    Stat.start := A_TickCount
    Sleep 300
    if (problem := StartHoney())
        return (ShowMenu(), Tell(problem))
    try problem := SetupQuest(here1)
    catch StopRun
        return ShowMenu()
    if (problem)
        return (ShowMenu(), Tell(problem))
    if (StopAt >= BusySince)
        return ShowMenu()
    global SellNow := false, BoostText := "", SpeedNow := 0, SpeedTries := 0
    if (SpeedTime && A_TickCount - SpeedTime > 120000)
        DoubtSpeed("new start, maybe new gear")
    Running := true, Starting := false
    Stat.start := A_TickCount, Stat.bags := 0, Stat.tokens := 0, Stat.field := here1 ? "Finding your zone" : S["Field"], Stat.pct := PollenPct()
    global ZoneField := "", ZoneSure := true
    global StatusTime := A_TickCount, GoodAt := StatusTime
    Resume(), TourStart()
    HideMenu()
    try CloseInventory()
    try ClosePage()                     ; an open page covers a part of the field
    catch Error as e
        LogError(e)
    Log("--- Started" (here1 ? " right here" : ": " S["Field"]) ", " S["Pattern"] ", goal " S["Goal"])
    DllCall("SetThreadExecutionState", "uint", 0x80000003)      ; the PC and the screen stay awake while it runs
    fails := 0, crashes := 0, crashTime := 0, why := ""
    while Running {
        try {
            first := here1, here1 := false
            done := GoOn ? GoOnHere() : first ? HereTrip() : FarmTrip()
            TourNext(done, "didn't get there or back")
            if done
                fails := 0
            else if (++fails >= 4)
                throw StopRun("4 failed trips in a row.")
            if GoalDone() {
                why := Quest.done ? (Quest.all ? "Quests done! Go claim them." (Quest.skipped != "" ? " Left for you: " Quest.skipped : "") : "Quest done! Go claim " Quest.title) : "Goal done! " Stat.bags " bags"
                if (S["Goal"] = HoneyGoal && !Quest.done)
                    why := "Goal done! You have " Commas(Stat.honey) " honey."
                break
            }
            TourFresh()
            if (Upd.got && AtHome && PollenPct() = 0)       ; just sold: the one safe moment to update in a run
                InstallUpdate(true)
        } catch Died as e {
            ReleaseAll(), NoteDeath(e.Message), TourNext(false, "died"), TourFresh(), fails := 0
            Status("Died. Going again")
        } catch StopRun as e {
            (Running && e.Message != "stopped") && TourNext(false, e.Message)
            if Rescue(e.Message) {
                fails := 0, TourFresh()
                continue
            }
            why := e.Message = "stopped" || !Running ? "" : e.Message
            break
        } catch Error as e {            ; never leave keys held and "Running" on after a crash
            LogError(e)
            ReleaseAll()
            TourFresh()
            crashes := A_TickCount - crashTime > 600000 ? 0 : crashes, crashTime := A_TickCount
            if (S["Night"] = "On" && Running && ++crashes <= 8) {
                Sleep 2000
                continue
            }
            why := "Something went wrong. " e.Message
            break
        }
    }
    if (why != "")
        StopMacro(why)
    ReleaseAll()
    DllCall("SetThreadExecutionState", "uint", 0x80000000)
}
StopMacro(why) {
    global Running, StopAt := A_TickCount      ; also stops what's still getting ready or reading your quests
    if !Running {
        if (Starting || QTab.busy)
            ReleaseAll(), ShowMenu(), Log("Stopped while getting ready")
        return
    }
    Running := false
    if (TypeEar && TypeEar.InProgress)
        TypeEar.Stop()
    ReleaseAll()
    Status(why)
    Tell(why " - " Stat.bags " bags in " Dur((A_TickCount - Stat.start) / 60000))
    ShowMenu()
}
; After Stop it still knows where you are, as long as you don't touch anything. If you walk, it finds
; the place again by itself. If you turn the camera, it has to start from the hive.
WatchHands() {
    global ViewKnown, Here
    if (Running || !ViewKnown || !WinActive(S["Target"]))
        return
    for k in ["RButton", "Left", "Right", "sc033", "sc034", "sc149", "sc151", "sc017", "sc018"]
        if GetKeyState(k, "P")
            return ViewKnown := false
    for k in ["sc011", "sc01E", "sc01F", "sc020", "sc039"]
        if GetKeyState(k, "P")
            Here := 0
}
GoalDone() {
    if (S["Goal"] = HoneyGoal) {
        if HoneyReached()
            return true
        if (Quest.on && Quest.done)     ; the quest is finished but the honey isn't, so keep farming
            Quest.on := false, Quest.done := false, Tell("Quest done! Go claim " Quest.title " when you like. I'm still farming honey.")
        return false
    }
    if (S["Goal"] = "Minutes")
        return A_TickCount - Stat.start >= S["GoalAmount"] * 60000
    if Quest.on
        return Quest.done
    if (S["Goal"] = "Bags")
        return Stat.bags >= S["GoalAmount"]
    return false
}
; Is the bag really full? One high reading isn't enough.
ReadyToSell() {
    if ((Stat.pct := PollenPct()) < SELL_AT)
        return false
    Wait(150)
    return (Stat.pct := PollenPct()) >= SELL_AT
}
FarmTrip() {
    global SellNow, AtHome, ViewKnown
    if JoinFirst {
        global JoinFirst := false
        if !Rejoin("asked to go to your own server")
            throw StopRun("stopped")
    }
    bag := PollenPct()
    if (bag < 0)
        throw StopRun("Can't read the pollen bar. Stopped safely.")
    if StillThere(bag) {                ; no reason to walk home with an almost empty bag
        Log("Still in " Stat.field ", so I keep farming")
        return FarmAndSell()
    }
    if (bag > 0 && AtHive()) {
        if (bag >= SELL_AT && !Convert())
            return false
        if !ViewKnown {
            SetTilt(20)
            if !FaceAway() {            ; we're at the hive, so sell first and then a reset costs nothing
                Log("Can't tell which way I'm looking. Selling and starting over from the hive")
                if !Convert()
                    throw StopRun("Couldn't sell at the hive")
                ResetToHive()
            }
            ViewKnown := true
        }
    } else if (!AtHome || !ViewKnown || !AtHive())
        GoHome()
    AtHome := false
    if (PollenPct() >= SELL_AT && !Convert())
        return false
    if ((!Quest.on || S["Goal"] = HoneyGoal) && GoalDone())
        return true
    SellNow := false
    if (Quest.on && Extras())            ; finished ones first: claim them and take the next
        ClaimQuests(), AtHome := false
    if Quest.on {                       ; a fresh look before choosing where to go
        if Quest.check                  ; something looked finished on the way: the quest menu knows
            Quest.check := false, WholeList(0)
        QuestTick(true)
        t0 := A_TickCount
        while (LooksDone() && !Quest.check && A_TickCount - t0 < 6000)      ; a bar looks full: be sure before leaving, not when it's already up there
            Wait(500), ReadQuests()
        if Quest.check
            Quest.check := false, WholeList(0), QuestTick(true)
        if (Quest.gone && ConfirmDone())
            return true
        if (!Quest.tasks.Length && Quest.skipped != "" && Quest.all)        ; the menu says there's more, but none of it is something it can do
            throw StopRun("I did everything I can. The rest needs you: " Quest.skipped)
        if VisitSpot()                  ; a free place a quest asks for, like the Wealth Clock
            return true
        if !PickJob() {                 ; never stop because of one bad look. The quest menu is the clearest, so read that first
            Log("It looks like the rest needs you. Reading the quest menu once more to be sure")
            WholeList(0), QuestTick(true)
            if (q := QuestNow([]))
                Quest.tasks := q.tasks
        }
        if !Quest.tasks.Length          ; it's done after all. The next round hands it in or stops
            return true
        if !PickJob()
            throw StopRun("The rest needs you: " Quest.tasks[1].text WhyNot(Quest.tasks[1]))
        PinOnly(Quest.all ? Quest.active : Quest.title) || PinOnly(Quest.all ? Quest.active : Quest.title)        ; only this one on the screen. Its bars say exactly how far it is
        if AntsDue() {
            AntTrip()
            return true
        }
    }
    Stat.field := FieldNow()
    want := Quest.on ? Quest.field : MyField()
    if (Stat.field != want)
        Tell(want " is too dangerous right now. I'll farm " Stat.field " for a few minutes, then go back.")
    if (Stat.field = Quest.field)
        Quest.until := 0
    Status("Running to " Stat.field)
    if (!FollowRoute(Stat.field) || !Arrive(CameBy)) {
        DoubtSpeed("missed " Stat.field)
        return false
    }
    return FarmAndSell()
}
; Something looked wrong and the trip was cut off. Are we simply still in the right field with room in the bag?
StillThere(bag) {
    if (bag <= 0 || bag >= SELL_AT || !ViewKnown || Stat.field != FieldNow() || AtHive())
        return false
    want := Stat.field
    if (!Here && !FindMyself())
        return false
    return Here && Stat.field = want
}
FarmAndSell() {
    UpdateBoosts()
    if !Farm()
        return false
    ProvenField(Stat.field), LearnSpeed()
    Status(ReadyToSell() ? "Bag full. Going home" : "Going home")      ; not full: a quest wants another field
    GoHome()
    return Convert()
}
; Resetting empties your bag, so with pollen in it we walk home instead. Returns true if we got there.
GoHome(tries := 0, t0 := A_TickCount) {
    global ViewKnown, TurnLost, AtHome := false
    if (PollenPct() = 0) {
        global NoWayHome := false
        ResetToHive()
        return AtHome := true
    }
    if (PollenPct() < 0)
        throw StopRun("Can't read the pollen bar, so I stopped to keep your pollen safe.")
    if NoWayHome
        return WaitAtHive()
    if (!ViewKnown && ClaimHere())      ; standing at a free hive
        return AtHome := true
    if (!ViewKnown && S["Night"] = "On" && OnGrass())
        Log("Pollen in the bag and standing in a field. Working out which one"), FindZone(&guessed), ViewKnown := ViewKnown && !guessed
    if (!ViewKnown && !OnGrass() && HomeByWall())
        return AtHome := true
    if !ViewKnown
        return SafeHome("There's pollen in your bag. Press F2 if you're standing in a zone, or walk to your hive and press Start.")
    if (!Here && Rescues.Length && HomeByWall())
        return AtHome := true
    if (!Here && !FindMyself())
        return SafeHome(LOSTBAG)
    Status("Walking home to sell"), WatchPage(true)
    t1 := A_TickCount
    while (A_TickCount - t1 < 12000) {  ; every way home starts in the middle, and one try can get cut off by a mob or the edge
        if (GoToSpot(0, 0, Here) && Abs(PosX) < 1 && Abs(PosY) < 1)
            break
        if (A_Index > 3 && Threats().Length)
            Dodge(Here)
    }
    Steer(""), Wait(150)
    if (KnownView(Stat.field) != "" && Alike(ViewNow(), KnownView(Stat.field)) <= 0.25 && RightWay(Here))
        loop 3                          ; it did look another way, so the middle was somewhere else too
            if GoToSpot(0, 0, Here)
                break
    if (!tries && IniRead(INI, "Test", "know", "0") = "1")
        Steer(""), TestEyes()
    Steer(""), LetGo()
    Log("Leaving from " Round(PosX, 1) ", " Round(PosY, 1) " in " Stat.field)
    field := Stat.field
    global Here := 0
    global RouteMissed := false
    SetWorld(field, PosX, PosY)
    global TripPath := []
    global HopAll := false, InAir := false
    ; the planned flight with the Glider. The Parachute is too slow for those, so with that one, or without, it walks
    flies := !UsesOld(field) && !UsesBlue(field) && S["GoHome"] != "Walk only" && S["Glider"] = "Glider" && GLIDES.Has(field) && IniRead(INI, "Test", "glide", "1") != "0"
    WatchMenu(true), hits := MenuHits
    try RunSteps(flies ? GLIDES[field] : HomeWay(field))
    finally HopAll := false
    if (MenuHits != hits && TurnLost) { ; the menu ate the camera turn. We haven't walked a step yet: look which way we face and start over
        Log("The menu swallowed the turn, checking the direction"), TurnLost := false
        SettleZone(field), ViewKnown := true
        return GoHome(tries, t0)
    }
    if InAir
        Tap("space", 30), InAir := false
    FinishTurn(), Steer("")
    if (RouteMissed && field = "Pine Tree" && UsesBlue(field)) {     ; Rose is right behind that cannon and lower down. So over there, and home from there
        Status("Missed the cannon. Going home through Rose instead")
        LookToward(RouteCam), Move("d", 4), Move("w", 32), Steer(""), Wait(400)
    }
    if RouteMissed                      ; that way didn't work, but there's another field close by to go home from
        return MissedHome(tries, t0, LOSTBAG)
    LookToward(RouteCam)
    last := HomeWay(field)[HomeWay(field).Length]
    if (last = "wall" ? HomeByWall(true) : last = "row" ? FindHive(false, "d") : last ~= "^hive" ? FindHive(false) : FindHive())
        return AtHome := ViewKnown := true
    Snapshot("no-hive-walking")
    if (HivesInSight() && HomeByWall(last != "wall"))       ; only when it sees them. Walking around without that ended at the Ant Challenge
        return AtHome := true
    return MissedHome(tries, t0, "Couldn't find the hive on foot. I stopped so you keep your pollen. Walk to your hive and press Start")
}
; The way home missed. One more try, only when it's sure which zone this is. After that, or after a minute and a half: join again. That works from
; anywhere and keeps the bag, and walking around lost never got anybody home
MissedHome(tries, t0, why) {
    global MissedAt := A_TickCount
    Mistake("missed the way home"), Log("Missed the way home from " Stat.field), TellSteps(), Snapshot("missed-home")
    if (tries < 3 && A_TickCount - t0 < 180000 && FindMyself(true)) {
        Log("I know where I am again: " Stat.field ". Once more from here")
        return GoHome(tries + 1, t0)
    }
    return SafeHome(why)
}
; Lost for real
SafeHome(why) {
    global AtHome, ViewKnown, RouteMissed := false
    Snapshot("lost-with-pollen")
    if (S["Night"] = "Off" || !Running)
        throw StopRun(why)
    ; Without a link to your server joining again could end in somebody else's, so then it never leaves the game just because it's lost
    if ((PollenPct() < 25 || S["Server"] = "") && GiveUpBag(why))         ; joining again takes about half a minute, and filling this little bit again takes less
        return ViewKnown := true
    Log("Lost with " Round(PollenPct()) "% in the bag. Joining again brings it home")
    if (Rejoin("I got lost") && Running)
        return AtHome := ViewKnown := true
    throw StopRun("stopped")
}
; Along the hives, left from the ramp first, until your own hive's prompt shows.
FindHive(fromRamp := true, first := "") {            ; fromRamp: the way home ended against the ramp, so it knows how far your hive is
    global RouteCam := Cam
    if AtHive()
        return true
    ; Coming from the plaza we could stand at any hive. Yours is on the right with a low number, so look there first
    n := HiveSlot(), right := !fromRamp && IsInteger(n) && n >= 1 && n <= 3
    first0 := right || first = "d" ? "d" : "a"
    for way in first0 = "d" ? ["d", "a"] : ["a", "d"] {
        if (A_Index = 2)                ; at the end of the row, behind the last pillar. Back out of that corner and up to the wall again
            Move("s", 6), Move(way, 7), UpToWall(), Move("s", 4.2)
        Steer(way), tiles := fromRamp && way = "a" && HOMES.Has(Stat.field) ? SkipHives(HomeWay(Stat.field)) : 0
        ; We know which one is yours, so go over that spot slowly. The button needs a moment, and running past it was a miss sometimes
        if (fromRamp && way = "a" && n && EndsAtRamp()) {
            ; Some hives are thicker, and then we stand too far from the wall. So back and forth over it, a bit closer every time
            for row in ["a", "d", "a"] {
                if (A_Index > 1)
                    Move("w", 2)
                loop 14 {                   ; wide enough for the hive before and after it too
                    Steer(""), Wait(280)
                    if AtHive() {
                        if (row = "a" && SlotAt(tiles - 4.5) != n)
                            Log("Your hive is number " SlotAt(tiles - 4.5) ", not " n), NoteHive(SlotAt(tiles - 4.5))
                        return true
                    }
                    if (Tour.list.Length && A_Index <= 6)
                        Snapshot("step-hive-" A_Index)
                    Move(row, 1.2), tiles += row = "a" ? 1.2 : -1.2
                }
            }
            Move("s", 3)
            Log("Stepped over your hive's spot, but no button (blue " PromptBlue() ")")
            Steer("a")
        }
        while (tiles < 62) {
            if (!n || way != first0) {      ; we don't know which one it is, or missed it the first time: give the button time at every step
                Move(way, 1.8), Steer(""), Wait(260), tiles += 1.8
                if (way != first0 && Mod(A_Index, 9) = 0)       ; and stay close to the wall
                    Move("s", 2), Move("w", 8), Move("s", 4.2), Steer("")
            } else
                Walk(0.5), tiles += 0.5
            if ((PromptBlue() < 20 && !MakingHoney()) || !AtHive())
                continue
            Steer("")
            loop 6 {                    ; make sure we didn't run past it
                Wait(300)
                if AtHive() {
                    if (fromRamp && way = "a" && EndsAtRamp() && SlotAt(tiles - 4.5) != n)
                        NoteHive(SlotAt(tiles - 4.5)), Log("Your hive is number " SlotAt(tiles - 4.5))
                    return true
                }
                Move(way = "a" ? "d" : "a", 1.2), Steer("")
            }
            Steer(way)
        }
        Steer("")
    }
    return false
}
; Off the route, but maybe in some other field: go to the grass, collect a little, and read which
; field the game says it is.
FindMyself(lost := false) {
    Status("Finding out where I am")
    if !WalkToGrass()
        return false
    HoldMouse()
    ; A route went wrong: then this can be any field, so never assume it's the one we came from. Look at the flowers and the size
    if !lost
        global TripPath := []
    else if WorldKnown
        TripPath.Push([WX, WZ])
    if (RecoverIn = "" && (lost || RouteMissed || A_TickCount - FarmedAt > 12000)) {
        global RouteMissed := false
        try {
            name := FindZone(&guessed)
            ; What it sees always wins. Counting steps is what just went wrong, so it never overrules the eyes, and a guess isn't good enough
            Log("By its looks this is " name (guessed ? ", but that's only a guess" : ""))
            return !guessed && !NoWayHome
        } catch StopRun as e {
            if !Running
                throw e
            Log("Can't tell where this is: " e.Message)
            return false
        }
    }
    was := Stat.field, recent := (RecoverIn != "" || A_TickCount - FarmedAt < 90000) && PLACES.Has(was)
    loop 8 {
        Wait(recent ? 700 : 1200)
        name := FieldFromMessages()
        if (name = "" && recent && A_Index >= 5 && OnGrass())
            name := was, Log("No message, but we were farming " was " a moment ago and there are flowers all around")
        if (name = "")
            continue
        Log("The game says this is " name)
        LookFromAbove(), NowIn(name)
        return true
    }
    return false
}
; We ended up in this field some other way. Look the way you'd look after coming from the hive, because
; the field's size and its way home are written for that direction, and find our spot in it.
NowIn(name) {
    global RouteCam := FieldCam(name), Here := 0
    LookToward(RouteCam)
    Stat.field := name
    global PosX := 0, PosY := 0, FixCount := -1, SpeedFix := SpeedFixes[OnBear], Here := PLACES[name], Tracks := [], Target := 0
    loop 4
        LookAround(), Wait(40)
    EnvPlace("Back in the flowers")
}
; Is Roblox's own menu open by accident? With it open no key walks anymore, they jump between Leave and Add Friend instead.
; Its blue Resume button gives it away. Press that and go on.
; While it's open it eats every key, also the ones that turn the camera. MenuHits tells the ways home that this happened.
WatchMenu(now := false) {
    static last := 0
    if (!now && A_TickCount - last < 1200 || A_TickCount - MenuWanted < 4000)
        return
    last := A_TickCount
    if !(y := MenuOpen())
        return
    global MenuHits += 1
    Mistake("the Roblox menu was open"), Log("The Roblox menu was open, closing it. " (A_TickCount - EscAt < 5000 ? "Someone pressed Esc " (A_TickCount - EscAt) " ms ago" : "Nobody pressed Esc") ". Sent: " SentKeys()), Snapshot("menu-open")
    global PausedMs, TrackTime, Dirs, StatusTime
    going := Dirs, keys := Held.Clone(), hold := WantHold, t0 := A_TickCount
    ReleaseAll()
    PointAt(windowWidth // 2 + 268, y), Sleep(350), Click("Down"), Sleep(90), Click("Up"), Sleep(600)
    PointAt(350, offsetY + 100)
    if MenuOpen()
        Send("{" KEYMAP["esc"] " down}"), Sleep(60), Send("{" KEYMAP["esc"] " up}"), Sleep(600)
    for k in keys {                     ; and on the way it was going
        if (k = "comma" || k = "period" || k = "space")
            continue
        Send "{" KEYMAP[k] " down}"
        Held[k] := true
    }
    if hold
        HoldMouse()
    TrackTime := 0, Dirs := going, PausedMs += A_TickCount - t0, StatusTime := A_TickCount
}
MenuOpen() {                            ; how far down the Resume button is, 0 when there's no menu
    UpdateWindow()
    if (windowWidth < 700 || windowHeight < 400)
        return 0
    top := windowHeight // 2, h := windowHeight - top - 20, rows := 0, y := 0
    bmp := Grab(windowX + windowWidth // 2 + 118 "|" windowY + top "|" 304 "|" h)
    IsBlue(x, y) => (v := Rgb(Gdip_GetPixel(bmp, x, y) & 0xFFFFFF), v[1] < 62 && v[2] > 34 && v[2] < 82 && v[3] > 88 && v[3] < 150 && v[3] - v[1] > 55 && v[3] - v[2] > 38)
    loop h // 9 {
        at := A_Index * 9 - 5, hits := 0
        loop 12
            hits += IsBlue(A_Index * 20 + 22, at)
        if (hits >= 7 && !IsBlue(4, at) && !IsBlue(299, at)) {      ; as wide as the button, not a blue floor
            rows++
            continue
        }
        if (hits <= 2 && rows >= 3 && rows <= 6) {
            y := top + at - 9 - rows * 9 // 2
            break
        }
        rows := 0
    }
    Gdip_DisposeImage(bmp)
    return y
}
OpenGameMenu() {
    global MenuWanted := A_TickCount
    loop 3 {                            ; look whether it's really there. A click on the button in the corner often did nothing, and then there was no reset at all
        if (A_Index = 2)
            PointAt(39, offsetY + 24), Wait(200), Click("Down"), Wait(100), Click("Up"), Wait(100), PointAt(350, offsetY + 100)
        else
            Tap("esc")
        t0 := A_TickCount
        while (A_TickCount - t0 < 900) {
            Wait(60)
            if MenuOpen()
                return Wait(120)
        }
    }
    Log("The Roblox menu didn't open"), Snapshot("no-menu")
}
ResetToHive() {
    ReleaseAll()
    global Here := 0, Foes := [], Health := 1, NoWayHome := false       ; that was about the place we were lost in, not about the next zone
    UpdateWindow(), LeaveShop()
    PointAt(350, offsetY + 100)
    loop 3 {
        if (!LetBagGo && (!FindBar(true) || (left := PollenPct()) < 0 || left >= 1))      ; bees can still drop off a last bit
            throw StopRun("Can't confirm an empty bag. No reset.")
        Wait(150), left := PollenPct()
        if (!LetBagGo && (left < 0 || left >= 1))       ; -1: can't read it, and that's not the same as empty
            throw StopRun("Can't confirm an empty bag. No reset.")
        OpenGameMenu(), ForgetSprinklers()
        Tap("r"), Wait(220)
        Tap("enter")
        t0 := A_TickCount
        Wait(500), SetTilt(20)          ; the camera can turn back to normal while you respawn
        Wait(Max(0, 3000 - (A_TickCount - t0)))     ; then wait until the hive prompt is back
        t0 := A_TickCount
        while (PromptBlue() < 20 && !MakingHoney() && A_TickCount - t0 < S["ResetWait"] * 1000)
            Wait(100)
        Wait(400)
        got := CheckClaim(A_Index)      ; just joined, so no hive yet? Claims one
        if (got = "again")
            continue
        if (got = "claimed" || FaceAway(true)) {
            global ViewKnown := true
            return
        }
        Log("Couldn't see the hive after reset " A_Index)
        Snapshot("no-hive-" A_Index)
        FlipTilt()                      ; maybe the tilt keys are the other way around here. The next try shows it
    }
    FlipTilt()                          ; three flips, so this puts it back how it was
    throw StopRun("Couldn't find your hive. Have you claimed one?")
}
; Resetting keeps your old camera angle, so look in all 8 directions. The one with the most
; hive gold at the bottom has its back to the hive, so that is the one facing the fields. The turn keys also snap
; the camera to exact 45 degree steps.
FaceAway(spawned := false) {
    global Cam
    Zoom("zoomin")                      ; zoomed out, the camera ends up inside the hive wall
    Turn(4)                             ; you usually respawn facing the hive, so check behind first
    Wait(200)
    middle := HiveScore()
    if (middle >= 60) {                 ; make sure it isn't one notch off
        Turn(1), Wait(100), right := HiveScore()
        Turn(-2), Wait(100), left := HiveScore()
        Turn(1)
        if (middle > left && middle > right) {
            Log("Facing the fields: " left " " middle " " right)
            Cam := 4
            return true
        }
    }
    Turn(1)
    ; Those exact shades change with the light, so now look for the wall of hives itself, all the way around
    loop 2 {
        scores := [], line := ""
        loop 8 {
            Wait(200), scores.Push(WallShare()), line .= " " scores[A_Index]
            Turn(1)
        }
        best := spawned && (best := SpawnWall(scores)) ? best : PickWall(scores, 4)     ; 4: you wake up facing your hive. At the first and last hive the wall is only on one side, so its middle is off
        Log("Hive wall by direction:" line " -> " best)
        if best
            break
        if AtHive() {                   ; your own button is right there, so it's only about the direction: the middle of where the gold is
            loop 8
                sum := scores[Mod(A_Index + 6, 8) + 1] + scores[A_Index] * 1.5 + scores[Mod(A_Index, 8) + 1], best := A_Index = 1 || sum > top ? (top := sum, A_Index) : best
            Log("Standing at your hive, so the wall is at " best)
            break
        }
    }
    if !best
        return false
    clicks := Mod(best + 3, 8)          ; the fields are straight behind it
    Turn(clicks > 4 ? clicks - 8 : clicks)
    Cam := 4
    if S["Debug"]
        Snapshot("facing-fields")
    return true
}
; Farms until the bag is full. Returns false if the bag stops filling (stuck or not in the field).
; The one gate every "we left the field" has to pass. Planters, sprouts, bosses, bubbles, flashes, night or whatever stands in
; front of the camera can fool one of these, so a single sign that we're still here is enough to stay.
StillFarming(place, why) {
    static lastWhy := "", lastTime := 0
    sign := "", t0 := A_TickCount
    loop {
        if (A_TickCount - FedAt < 4000)
            sign := "the bag is filling up"
        else if MapSure()
            sign := "I know where I am on the map"
        else if OnGrass()
            sign := "flowers all around"
        else if FieldSpanMatches(place)
            sign := "both edges fit"
        else if (FieldFromMessages() = Stat.field)
            sign := "the game says so"
        if (sign != "" || A_TickCount - t0 > 2500)
            break
        Steer(""), Wait(250)
    }
    if (sign != "" && (why != lastWhy || A_TickCount - lastTime > 20000))
        lastWhy := why, lastTime := A_TickCount, Log("Ignored: " why ". Still in " Stat.field ", " sign)
    return sign != ""
}
Farm(guessed := false) {
    global FieldLocked := true
    try {
        loop {
            try return FarmLoop(guessed)
            catch OtherZone as e
                MoveInto(e.Message), guessed := false, FieldLocked := true
        }
    }
    finally FieldLocked := false
}
FarmLoop(guessed) {
    global ZoneSure
    global Here, FixCount
    Status("Farming")
    place := PLACES[Stat.field], pattern := Quest.on || Tour.list.Length ? PATTERNS[1] : S["Pattern"], steps := PatternSteps(pattern, place)
    best := start := PollenPct(), bestTime := A_TickCount, pausedAt := PausedMs
    full := 0, wrongName := 0, candidate := "", recoveries := []
    global NameTime := A_TickCount
    global Shots := 0, ShotTime := 0
    HoldMouse()
    evading := false
    path := [], px := 0, py := 0        ; turn the pattern into fixed spots, so it can't wander off
    for step in steps {
        side := (InStr(step[1], "d") ? 1 : 0) - (InStr(step[1], "a") ? 1 : 0)
        up := (InStr(step[1], "w") ? 1 : 0) - (InStr(step[1], "s") ? 1 : 0)
        part := side && up ? 0.70711 : 1
        px += side * step[2] * part, py += up * step[2] * part
        path.Push([px, py])
    }
    if WAYS.Has(pattern) {
        path := []
        for p in WAYS[pattern]
            path.Push([p[1] * Min(10, place.wide * 0.78), p[2] * Min(10, place.long * 0.78)])
    }
    loop {
        for spot in path {
            if (pattern = PATTERNS[1])
                spot := SmartSpot(place)
            if (Foes.Length && Risky(spot[1], spot[2]))     ; a mob is standing there, so farm the other side
                spot := [-spot[1], -spot[2]]
            global FarmedAt := A_TickCount
            if Foes.Length
                Brake(place, 0.4), NameFoes()
            LeaveDark(place)
            if !evading && !Fleeing && !GetTokens(place) {
                Status(Foes.Length && Foes[1].boss ? "Farming around the boss" : "Farming")
                if (Foes.Length && Risky(spot[1], spot[2]))
                    Steer(""), Wait(120), LookAround()
                else
                    GoToSpot(spot[1], spot[2], place, true)
            }
            if (SprinklersDue && !Hopping && !Threats().Length && (Foes.Length ? Foes[1].boss && !Risky(0, -4.7) && !Risky(0, 4.7) && !Risky(4.7, 0) && !Risky(-4.7, 0) : A_TickCount - FoeTime > 4000))
                PlaceSprinklers(place), HoldMouse()
            if PromptBlue() > 20 {      ; a planter's, or did we die and stand at the hive?
                if AtHive() {        ; the hive's own prompt, so we must have died
                    ReleaseAll(), NoteDeath(Stat.field)
                    Status("Died. Going again")
                    return false
                }
                if !StillFarming(place, "a button prompt") {
                    Here := 0, Mistake("standing next to something that is not in the zone"), Snapshot("left-field"), Log("Next to something you can use, so this isn't the field")
                    Status("Left the field. Going back")
                    ReleaseAll()
                    return false
                }
            }
            if (A_TickCount - NameTime > (guessed ? 900 : 12000)) {   ; now and then read which field the game says this is
                said := FieldFromMessages()
                global NameTime := A_TickCount - (said != "" && said != Stat.field ? 9000 : 0)
                if (said != "") {
                    wrongName := said = Stat.field ? 0 : said = candidate ? wrongName + 1 : 1
                    candidate := said
                    if (said = Stat.field)
                        guessed := false, ZoneSure := true
                }
                if (guessed && said != "" && said != Stat.field && !Quest.on)     ; we weren't sure, and now the game says it
                    throw OtherZone(said)
                if (wrongName >= 3) {
                    Mistake("farming in the wrong zone: " said), Snapshot("wrong-field"), Log("The game says this is " said ", not " Stat.field)
                    if (ZoneField != "" && !ZoneSure && !Quest.on)       ; only when F2 never knew for sure where you started
                        throw OtherZone(said)
                    NowIn(said)         ; now we know the way home from here
                    Status("This is " said ". Going home from here")
                    ReleaseAll()
                    return false
                }
            }
            if (WrongField() && !StillFarming(place, "no red flowers")) {
                Mistake("fell out of the zone"), Snapshot("left-field"), Here := 0
                Status("Fell off the mountain. Going back")
                ReleaseAll()
                return false
            }
            if SellNow {
                Status("Selling now")
                ReleaseAll()
                return true
            }
            if QuestTick() {
                Status(Quest.gone >= 4 ? "Quest looks done. Checking" : "Next task: " Quest.field)
                ReleaseAll()
                return true
            }
            if (FieldNow() != Stat.field) {
                Status(Stat.field = SAFE_FIELD ? "Going back to " FieldNow() : !Fleeing ? "Time for " FieldNow() : "Danger coming. Leaving")
                ReleaseAll()
                return true
            }
            Brake(place, 0.6)           ; looking for mobs takes a moment
            WatchPage()
            if (Dirs = "" || A_TickCount - BoostTime > 8000)
                Steer(""), UpdateBoosts()
            static zoomed := 0
            if (A_TickCount - GridAt > 5000 && A_TickCount - zoomed > 12000)     ; no flowers readable for a while: then the camera may be too close
                zoomed := A_TickCount, Zoom("zoomout")
            evading := Dodge(place)
            if (!evading || !CamTime)
                CheckCamera(place)
            if (Upd.got && !Quest.on && !Threats().Length && !Bump)
                InstallUpdate(true, place)
            if (Lost() && !StillFarming(place, "no grass in sight")) {
                while (recoveries.Length && A_TickCount - recoveries[1] > 30000)
                    recoveries.RemoveAt(1)
                if (recoveries.Length >= 2)
                    throw StopRun("Lost the field again. Keeping your pollen.")
                recoveries.Push(A_TickCount)
                RecoverField(place)
            }
            was := Stat.pct, Stat.pct := p := PollenPct()
            if (p > was && was >= 0)
                global FedAt := A_TickCount, GoodAt := FedAt
            RecordField(p)
            if (p > best)
                best := p, bestTime := A_TickCount, pausedAt := PausedMs
            full := p >= SELL_AT ? full + 1 : 0
            if (full >= 2) {
                ReleaseAll()
                return true
            }
            if (S["Goal"] = "Minutes" && GoalDone()) {
                ReleaseAll()
                return true
            }
            if (A_TickCount - bestTime - (PausedMs - pausedAt) > 40000) {
                if (best - start < 0.5)
                    Missed(Stat.field, CameBy)
                ForgetHive()            ; maybe you changed hives, so measure again
                Status("Left the field. Going back")
                Mistake("the bag stopped filling"), Snapshot("not-filling")
                ReleaseAll()
                return false
            }
        }
    }
}
; For building the token and edge finder: up to 40 pictures of the field, with where we think we are.
RecordField(pct) {
    global Shots, ShotTime
    if (!S["Debug"] || Shots >= 40 || A_TickCount - ShotTime < 1500)
        return
    Shots++, ShotTime := A_TickCount
    Snapshot("field-" Format("{:02}", Shots))
    Log(Format("Field {} x={:.1f} y={:.1f} bag={}", Shots, PosX, PosY, pct))
}
; Makes honey until the bag reads empty. Pressing E twice would cancel it, so it only
; presses again when the bag has stopped going down.
Convert(again := false) {
    p := Stat.pct := PollenPct()
    if (p = 0)
        return true
    if (p < 0)
        throw StopRun("Can't read the pollen bar, so I stopped to keep your pollen safe.")
    counts := p >= 90
    if !AtHive() {
        Status("Can't see Make Honey. Trying again")
        Snapshot("no-make-honey")
        return false
    }
    Status("Making honey")
    if !MakingHoney()
        Tap("e")
    empty := 0
    low := start1 := p, lowTime := start := A_TickCount, tries := 1, honey := HoneyLook(), still := emptyAt := 0
    loop {
        Wait(500)
        Stat.pct := p := PollenPct()
        empty := p = 0 && !MakingHoney() ? empty + 1 : 0
        ; The bag says 0 as soon as the bees took the last of it, but they're still making honey out of that. Leave now and they put it back: up to
        ; 15% of a bag. While they work your honey goes up, so go when it has stood still for 3 seconds
        now := HoneyLook()
        if (p > 0 || !SameLook(honey, now))
            still := A_TickCount, lowTime := p > 0 || MakingHoney() ? lowTime : A_TickCount
        honey := now, emptyAt := p > 0 ? 0 : emptyAt || A_TickCount
        if (empty >= 2 && (A_TickCount - still >= 3000 || A_TickCount - emptyAt > 120000)) {      ; empty, and the prompt is back to normal
            if counts
                Stat.bags++
            global GoodAt := A_TickCount
            Log("Converted. Bags: " Stat.bags ". The bees needed " Round((still - emptyAt) / 1000, 1) " s more after the bag was empty"), NextTurn()
            return true
        }
        if (p < low)
            low := p, lowTime := A_TickCount
        else if (low >= start1 && A_TickCount - lowTime > (MakingHoney() ? 15000 : 3500)) {     ; nothing happens at all
            if (++tries > 3 || MakingHoney()) {     ; "making honey" for 15 s with a full bag: that red is something else
                Log("Pressed E three times and the bag stays full, so this isn't my hive"), Snapshot("not-my-hive")
                return HomeByWall() && !again && Convert(true)
            }
            if (AtHive() || OnPad())
                Tap("e")
            lowTime := A_TickCount
        }
        if (A_TickCount - lowTime > 40000) {
            if (++tries > 3) {
                Status("Couldn't make honey. Trying again")
                return false
            }
            if !MakingHoney() {
                if (!AtHive() || PollenPct() <= 0)
                    return false
                Tap("e")
            }
            lowTime := A_TickCount
        }
        if (A_TickCount - start > S["ConvertMinutes"] * 60000)
            return false
    }
}
; Last on purpose: this only loads the first time it is needed.
#Include lib\OCR.ahk
