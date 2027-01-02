; Keeps a run going all night: joins again after losing the connection, and gets itself out of trouble instead of stopping.
; The disconnect picture, the join link and the order of the steps are from Natro Macro (GPL v3).
bitmaps["disconnected"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAGQAAAASBAMAAABft2a7AAAAElBMVEU5Oz38/Pz8/f39/f3+/v7///+Pg9IaAAAALElEQVR42mMYBcMGCAoKCikbQ4ELFIRCQQiU72wMBUqCgoIMoSSDUS100AIAwSaP+Z3P8L8AAAAASUVORK5CYII=")
global StatusTime := A_TickCount            ; when something last changed
global Rejoining := false, Rescues := [], Rejoins := 0, LetBagGo := false, GaveUp := []

; The gray "Disconnected" box in the middle of the game.
SeesDisconnect(read := false) {
    if !UpdateWindow()
        return false
    bmp := Grab(windowX + windowWidth // 2 - 250 "|" windowY + windowHeight // 2 - 160 "|500|320")
    found := Gdip_ImageSearch(bmp, bitmaps["disconnected"], , , , , , 2) = 1, text := ""
    if (!found && read)                 ; other sizes and other words, like "Connection Error"
        try for line in OcrLines(bmp, 0)
            text .= line.text " "
    Gdip_DisposeImage(bmp)
    return found || text ~= "i)disconnected|connection (error|lost)|reconnect|error code|same account|been kicked"
}
; Checked while it works. Called from Guard() all the time, so mostly it does nothing.
global GoodAt := A_TickCount           ; when it last got pollen or made honey
; The Roblox menu: how often it was open without us wanting it, when somebody really pressed Esc, and whether it swallowed a camera turn
global MenuHits := 0, EscAt := -99999, TurnLost := false
InstallKeybdHook
EscSeen(*) {
    global EscAt := A_TickCount
}
Hotkey "~*Escape", EscSeen              ; only a real press counts here, never one of the macro's own. Roblox still gets it
global MenuWanted := 0                  ; when the macro itself opened the Roblox menu
WatchConnection() {
    static last := 0, slow := 0
    if (Rejoining || A_TickCount - last < 3000)
        return
    if (A_TickCount - last > 20000)     ; you were doing something else, so that time doesn't count
        global GoodAt := A_TickCount
    last := A_TickCount
    ; The last guard: no pollen and no honey for 10 minutes means it isn't farming, whatever it thinks it's doing
    if (Running && A_TickCount - GoodAt > 600000 && !(Stat.status ~= "i)honey|wait")) {
        global GoodAt := A_TickCount
        Snapshot("nothing-done")
        throw StopRun("Nothing got done for 10 minutes")
    }
    ; The same step for this long? Then it's stuck somewhere. It once stood in a corner for 20 minutes, until Roblox kicked it out
    if (Running && !Here && StatusTime && A_TickCount - StatusTime > 150000 && !(Stat.status ~= "i)honey|wait|movespeed")) {
        global StatusTime := A_TickCount
        Snapshot("stuck")
        throw StopRun("Stuck at: " Stat.status)
    }
    if SeesDisconnect(A_TickCount - slow > 45000 && (slow := A_TickCount))
        throw StopRun("Disconnected")
}
Offline() => !WinExist(S["Target"]) || WinExist("Roblox Crash") || SeesDisconnect(true)

; Something ended the run. True: it's fixed, go on farming.
Rescue(why) {
    global Rescues, Here, AtHome, ViewKnown, NoWayHome, Foes, Tracks, Target
    early := A_TickCount - Stat.start < 60000 && !A_Args.Length      ; started by itself after an update or an error? Then nobody is watching
    if (S["Night"] = "Off" || why ~= "i)^stopped$|time limit|cost items|needs you|choose" || early && why ~= "i)not in a zone|flowers here|stand in a field")
        return false
    ReleaseAll()
    Log("Trouble: " why), Mistake(why)
    if Offline()
        return Rejoin(why)
    while (Rescues.Length && A_TickCount - Rescues[1] > 900000)
        Rescues.RemoveAt(1)
    Rescues.Push(A_TickCount)
    Here := 0, NoWayHome := false, Foes := [], Tracks := [], Target := 0, AtHome := false
    bag := PollenPct()
    if (Rescues.Length <= 1 && !(why ~= "10 minutes")) {          ; just try again from where we are, once. More tries only cost time
        Status("Trying again"), Sleep(2500)
        return Running
    }
    if (S["Server"] = "" && GiveUpBag(why) && Running)
        return true
    return Running && Rejoin("I kept getting stuck")
}
; The very last step, when even joining again three times didn't get it to a hive: reset. That empties the bag, but one bag is worth less than the rest of the night (Noah decided this).
; Only with "Never stop" on, and never as the first answer. True: standing at the hive again.
GiveUpBag(why) {
    if (S["LostReset"] = "Off")
        return false
    global LetBagGo := true, GaveUp, AtHome
    while (GaveUp.Length && A_TickCount - GaveUp[1] > 1200000)
        GaveUp.RemoveAt(1)
    GaveUp.Push(A_TickCount)
    if (GaveUp.Length > 3)              ; resetting again and again doesn't help either
        return LetBagGo := false
    Mistake("gave up the bag"), Snapshot("gave-up-bag"), Log("Gave up a bag at " Round(PollenPct()) "% so the run goes on: " why)
    Tell("I got lost. Resetting now, then I keep farming.")
    try {
        ResetToHive()
        return AtHome := true
    } catch StopRun as e {
        if (!Running || e.Message ~= "^stopped$|Time limit")
            throw e
        Log("The reset didn't work: " e.Message)
        return false
    } finally
        LetBagGo := false
}
; Closes Roblox, joins Bee Swarm again and claims a hive. Keeps trying until it works or you press Stop.
Rejoin(why) {
    global Rejoining := true, Rejoins, PausedMs, Rescues := []
    t0 := A_TickCount, big := true, ForgetSprinklers()
    try big := WinGetMinMax(S["Target"]) = 1
    bag := PollenPct(), joined := 0
    Tell(why = "Disconnected" || why ~= "closed|window" ? "Lost the connection! Joining again." : "Joining again: " why)
    try {
        loop {
            n := A_Index
            Status("Joining again, try " n)
            if (n > 1) {                ; no internet yet? Ask less and less often
                t1 := A_TickCount, pause := Min(300, 10 * n) * 1000
                while (A_TickCount - t1 < pause && Running)
                    Sleep 250
            }
            if !Running
                return false
            if (JoinGame(big) && Running) {
                Rejoins++, Stat.field := FieldNow()
                Log("Back in the game after " Dur((A_TickCount - t0) / 60000) ", try " n ". The bag was " bag "% and is " PollenPct() "% now")
                try {
                    if NewHive()
                        return true
                } catch StopRun as e {
                    if (e.Message ~= "^stopped$|Time limit")
                        return false
                    Log("After joining: " e.Message)
                }
                Snapshot("no-hive-joined")
                if (++joined >= 3 && GiveUpBag("joined " joined " times and couldn't get to a hive"))
                    return true
            }
        }
    } finally
        Rejoining := false, PausedMs += A_TickCount - t0
}
JoinGame(big) {
    static last := ""
    if (ServerId() != "" && WinExist(S["Target"]) && !last)
        last := FullServer              ; the server the run started in, to get back into exactly that one
    if (hwnd := WinExist(S["Target"])) {
        pid := WinGetPID(hwnd)
        try WinClose(hwnd)
        if !WinWaitClose(hwnd, , 4)
            try ProcessClose(pid)
        Sleep 1500
    }
    code := RegExMatch(S["Server"], "i)privateServerLinkCode=([\w-]+)", &m) ? "&linkcode=" m[1] : ""
    link := S["Server"] ~= "i)share\?code=" && RegExMatch(S["Server"], "i)code=(\w+)", &m) ? "roblox://navigation/share_links?code=" m[1] "&type=Server" : code != "" || last = "" ? "roblox://placeID=1537690962" code : "roblox://experiences/start?placeId=1537690962&gameInstanceId=" last
    if (S["JoinTest"] != "")
        link := S["JoinTest"]
    try Run link
    catch as e
        return (Log("Can't open Roblox: " e.Message), false)
    if !WaitFor(() => WinExist(S["Target"]), 240)         ; an update of Roblox can take a while
        return (Log("Roblox didn't open"), false)
    Sleep 1500
    try big ? WinMaximize(S["Target"]) : 0
    seen := 0, t0 := A_TickCount
    while (A_TickCount - t0 < 240000) { ; the pollen bar at the top means the game is there
        if !Running
            return false
        Sleep 700
        if !WinExist(S["Target"]) {
            if !WaitFor(() => WinExist(S["Target"]), 30)
                return (Log("Roblox closed again"), false)
            continue
        }
        try WinActivate S["Target"]
        if (Mod(A_Index, 4) = 0 && SeesDisconnect(true))
            return (Log("Disconnected while joining"), false)
        seen := FindBar(true) ? seen + 1 : 0
        if (seen >= 3)
            return (Sleep(2500), SetSpeed(), FindOffset(), UpdateWindow(), true)
    }
    Log("The game didn't load"), Snapshot("not-loaded")
    return false
}
WaitFor(ready, seconds) {
    t0 := A_TickCount
    while (A_TickCount - t0 < seconds * 1000) {
        if !Running
            return false
        if ready()
            return true
        Sleep 300
    }
    return false
}
; Just joined, standing at the spawn: claim a free hive, and sell what's still in the bag.
NewHive() {
    global Here := 0, AtHome := false, ViewKnown := false, NoWayHome := false, Foes := [], Tracks := [], Target := 0, Cam := 0, RouteCam := 0, Health := 1
    ForgetHive()
    if Quest.on && !SeesQuests()
        MenuTab(84, TabOff)
    PointAt(350, offsetY + 100)
    loop 2 {
        ; the game always starts you looking at the hives, so when the wall can't be recognized, trust that the first time
        got := PromptKind() = "own" || (FaceHives() || A_Index = 1) && ClaimHive()
        if got {
            ViewKnown := true
            if (PollenPct() > 0)
                Convert()
            return AtHome := true
        }
        if (PollenPct() != 0)
            continue
        ResetToHive()                   ; from the spawn point it's surer. This claims one too
        return AtHome := true
    }
    return false
}
