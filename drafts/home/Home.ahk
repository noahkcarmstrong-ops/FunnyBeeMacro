; Getting home with a full bag, also when you click on your second monitor halfway. The way home is walked
; blind, so every step and every camera turn has to count. A bag with pollen is never reset.
global LostAt := 0, PauseGone := 0, JumpTime := 0, AgainAt := 0

; Windows tells the exact moment another window comes to the front. Checking now and then would be too late:
; Roblox already stopped walking by then, and the steps would still be counted.
WatchFocus() {
    static hook := 0
    if !hook
        hook := DllCall("SetWinEventHook", "uint", 3, "uint", 3, "ptr", 0, "ptr", CallbackCreate(FocusMoved, , 7), "uint", 0, "uint", 0, "uint", 0, "ptr")
}
FocusMoved(hook, event, hwnd, obj, child, thread, time) {
    global LostAt
    if (Running && !LostAt && hwnd && hwnd != WinExist(S["Target"]))
        LostAt := A_TickCount - ((A_TickCount - time) & 0xFFFFFFFF)
}
SetTimer WatchFocus, -100

; Count our steps up to the moment of the click, not up to the moment we noticed it.
StopCounting() {
    global TrackTime, PauseGone
    Sleep -1                            ; lets the message from Windows come in
    late := LostAt ? A_TickCount - LostAt : 0
    if (late < 0 || late > 400)         ; can't be right
        late := 0
    if (TrackTime && Dirs != "") {
        DllCall("QueryPerformanceFrequency", "Int64*", &freq := 1)
        TrackTime += Round(late / 1000 * freq)
        PauseGone += Track(0)           ; Walk adds this to what it already walked
    }
}
CountAgain(keys, jumped) {
    global LostAt := 0, AgainAt := A_TickCount + 130
    if (jumped && keys.Count) {         ; that jump ended early, so do it again
        Send "{" KEYMAP["space"] " down}"
        Sleep 100
        Send "{" KEYMAP["space"] " up}"
    }
}
JumpNow() {
    global JumpTime := FlyDue ? 0 : A_TickCount
}
; A slow Roblox can miss the first press after coming back. Pressing a held key again changes nothing.
PressAgain() {
    global AgainAt
    if (!AgainAt || A_TickCount < AgainAt)
        return
    AgainAt := 0
    for k in Held
        if InStr("wasd", k)
            Send "{" KEYMAP[k] " down}"
}

; Really empty? A reset throws the pollen away, so one wrong look at the bar must never be enough.
EmptyBag() {
    loop 3 {
        Guard()
        p := PollenPct()
        if (p < 0)
            throw StopRun("I can't see your pollen bar, so I stopped to keep your pollen safe.")
        if (p >= 1)
            return false
        Wait(150)
    }
    return true
}
; Before leaving: is the camera really facing the way we think?
CheckWay() {
    global CamTime := 0, Cam, RouteCam, FixCount, PosX, PosY
    Steer(""), CheckCamera(Here)
    field := Stat.field, place := Here
    loop 4
        if GoToSpot(0, 0, place)
            break
    Steer(""), Wait(200)
    if (NoWayHome || (want := KnownView(field)) = "" || (fit := Alike(ViewNow(), want)) > 0.3)
        return
    Log("The view from here doesn't look right (" Round(fit, 2) "), so looking around first")
    LetGo()
    if FaceKnownWay(field, Abs(place.long - place.wide) >= 2)
        FixCount := -1, PosX := PosY := 0, Settle(), Cam := RouteCam := FieldCam(field)
    else
        LookToward(RouteCam)
}
; From the middle of the field to your hive. True if we got there.
WalkHome(steps) {
    Status("Walking home to sell")
    loop 4
        if GoToSpot(0, 0, Here)         ; every way home starts in the middle
            break
    Steer(""), LetGo()
    global Here := 0
    RunSteps(steps)
    FinishTurn(), Steer("")
    LookToward(RouteCam)
    return FindHive()
}
; No hive on foot. Find a field, find out which one it is, and walk home from there. Two more tries.
HomeAgain() {
    global ViewKnown
    tried := Stat.field
    loop 2 {
        Snapshot("no-hive-try-" A_Index)
        Status("Took a wrong turn. Finding my way, try " A_Index " of 2")
        found := FindField()
        if (found = "hive") {           ; only half sure where the camera looks now, so the next trip starts fresh
            ViewKnown := false
            return true
        }
        if (found = "")
            continue
        try
            name := FindZone(true)
        catch StopRun as e {
            if !(e.Message ~= "^(You're not in a zone|I can't read the flowers|I can't tell)")
                throw e                 ; you pressed Stop, or Roblox was closed
            Log("Not sure where this is: " e.Message)
            continue
        }
        if NoWayHome {
            Log("This is " name ", but I can't tell which way to go from here")
            continue
        }
        if WalkHome(HOMES2.Has(name) && name = tried && A_Index = 1 ? HOMES2[name] : HOMES[name])
            return true
    }
    return false
}
; Looks around for flowers and walks to them. If there are none, it hops somewhere else and looks again.
; Returns "field", "hive" when it walks into your hive on the way, or "".
FindField() {
    global RouteCam, Here := 0
    LetGo(), Steer(""), Zoom("zoomout"), SetTilt(50)
    for way in ["s", "wa", "s", "a", "s", ""] {     ; the hives are ahead, the fields are behind us
        front := Cam, best := 0
        loop 4 {
            RouteCam := Cam, Wait(200)
            if SeesField()
                return "field"
            if (Patch && (!best || Patch.dist < best.dist))
                best := {dist: Patch.dist, cam: Cam}
            Turn(2)
        }
        if best {
            LookToward(best.cam), RouteCam := Cam
            if WalkToGrass()
                return "field"
        }
        LookToward(front), RouteCam := Cam
        if (way = "")
            break
        loop 4 {
            Steer(way), Tap("space", 80), Walk(3)
            if (PromptBlue() > 20 || MakingHoney()) {
                Steer(""), Wait(300)
                if AtHive()
                    return "hive"
            }
        }
        Steer("")
    }
    return ""
}
