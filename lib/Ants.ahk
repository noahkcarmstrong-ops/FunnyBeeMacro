; "Defeat ants" quests: takes the free Ant Pass behind the hives, then does the Ant Challenge with it.
; The way there and the prompt pictures come from Natro Macro (GPL-3.0, nm_Ant and gtc-antpass).
; It only ever takes the free pass. The dispenser right next to it costs 10 tickets, so it never presses E
; there: it needs to see the word "Free" first. And it always keeps your old Ant Amulet.
;
; Starts at your own hive, like after a reset, NOT at the ramp. "a 52" is enough from every hive slot:
; the wall at the end stops you, so the slot doesn't matter.
global ANT_ROUTE := ["w 3", "a 52", "w 3", "down w", "jump 300", "down d", "go 5", "up d", "jump 300", "up w", "wait 500"
    , "w 2", "d 15", "wd 6", "w 7", "sa 5", "w 23", "a 12", "wa 8", "w 10", "d 5", "wd 25", "a 25", "s 17"]
global ANT_START := ["wd 12", "w 4"]    ; from the free dispenser to the pad where the challenge starts
global ANT_BEES := 20                   ; the gate in front of it wants 20 bees
bitmaps["passfull"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAB0AAAANAQMAAABvi/fXAAAABlBMVEUAAAD3//lCqWtQAAAAAXRSTlMAQObYZgAAAExJREFUeAEBQQC+/wAGAMAAAA8AwAAACYDB+AAYgMH4ABCAwYAAEMDBgAAwwMGAACBAwYAAP+DBgABgIMGAAEAgwYAAQBDBgADAEMGAw1sXQS/tL+4AAAAASUVORK5CYII=")
bitmaps["passnone"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACMAAAAHAQMAAAC4KmY6AAAABlBMVEUAAAD3//lCqWtQAAAAAXRSTlMAQObYZgAAADVJREFUeAEBKgDV/wB/A/gfwADBgggQQADBhgwwYADBhgwwYADBhgwwYADBh/w/4ADBh/w/4DR2EGRmE1R+AAAAAElFTkSuQmCC")
bitmaps["passcooldown"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACAAAAALAQMAAAAk3x1CAAAABlBMVEUAAAD3//lCqWtQAAAAAXRSTlMAQObYZgAAAEJJREFUeAEBNwDI/wDAA/B8AMADAIIA/gMAAADAAwEBAMADAQEAwAMB/wDAAwD+AMADAAAAwAMAgADAAwDGAMADADiYVQ4O+iTe6QAAAABJRU5ErkJggg==")
bitmaps["keep"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAAEIAAAAcAQMAAADvHvssAAAABlBMVEUAAAD3//lCqWtQAAAAAXRSTlMAQObYZgAAAIBJREFUeNqVzjEOwjAQRNGxLHmbyLmAJa6RY6WkQitxMR9lIwpKWgrLy8pgkyJNfvW6GUjCL1mGrkPrkHRtuevBsOgGPNm/XSE1gYqvpIwX4kSB7gzFFIInl6GcQmzavoIpX+qsJogcaE2I2MmZlr/6hqS5kO3C1B5UU2yv0DuhDxaLPafi+H0cAAAAAElFTkSuQmCC")

; ---------------------------------------------------------------- planning
; "Defeat 15 Ants", "Defeat 10 Flying Ants"... Returns the kind of ant, or "" if it's something else.
AntName(text) {
    if !RegExMatch(text, "i)\b[a4]n[tl1][s5]?\b")
        return ""
    for name in ["Flying", "Fire", "Army", "Giant"]
        if (Near(text, name " ") <= (StrLen(name) > 4 ? 1 : 0))
            return name " Ants"
    return "Ants"
}
AntIni(key, set?) {
    if !IsSet(set)
        return IniRead(INI, "Ants", key, "")
    IniWrite set, INI, "Ants", key
}
AntWait() {                             ; minutes until it's worth going again
    at := AntIni("next")
    return at != "" && IsTime(at) ? Max(0, DateDiff(at, A_NowUTC, "Seconds") / 60) : 0
}
AntNext(minutes) => AntIni("next", DateAdd(A_NowUTC, Round(minutes * 60), "Seconds"))
AntFails() => Integer("0" AntIni("fails"))
; Can this player do ants at all? After 3 failed trips in a row it's a no, until the break is over.
AntsOk() => Extras() && (AntIni("works") = 1 || MaxBees() >= ANT_BEES) && (AntFails() < 3 || AntWait() = 0)
AntsLeft() {
    for t in Quest.tasks
        if (t.kind = "ant" && t.pct < 100)
            return true
    return false
}
AntsDue() => Extras() && Quest.on && (AntsLeft() || AntIni("owed") = 1) && AntsOk() && AntWait() = 0
; A challenge is 5 minutes and there's one free pass every 2 hours. Kills per challenge are a careful guess.
AntMinutes(t) {
    each := t.mob = "Ants" ? 30 : t.mob = "Giant Ants" ? 2 : 6
    return AntWait() + 8 + (Max(1, Ceil((t.need - t.have) / each)) - 1) * 120
}

; ---------------------------------------------------------------- the trip
; Only called at the hive. The bag has to be empty, because this starts with a reset. Always plans the next
; time before it returns, so the other tasks get their turn.
AntTrip() {
    global AtHome, HopAll := false, RouteCam
    if (PollenPct() >= 1 && (!Convert(0.9) || PollenPct() >= 1)) {
        Log("Ants: the bag isn't empty, so not now"), AntNext(10)
        return
    }
    AtHome := false, Stat.field := "Ant Challenge", got := ""
    loop 2 {
        t0 := A_TickCount
        ResetToHive()
        CheckSpeed()
        Status("Going to the ants")
        Wait(Max(0, 20000 - (A_TickCount - t0)))    ; your bees need a moment after a reset
        RouteCam := 0
        RunSteps(ANT_ROUTE)
        FinishTurn(), Steer(""), Zoom("zoomout")
        got := TakeAntPass()
        if (got != "lost" || PollenPct() >= 1)
            break
    }
    if (got = "lost")
        return AntFailed("couldn't find the free Ant Pass")
    if (got = "cooldown") {             ; no idea how long it still takes
        Log("Ants: the free pass isn't ready yet"), AntNext(40)
        return
    }
    owed := AntIni("owed") = 1
    if (got = "taken")
        AntNext(120)
    AntIni("owed", 0)
    if (got = "taken" && owed) {        ; this one replaces a pass of yours, see below
        Status("Put your Ant Pass back")
        return
    }
    if !AntsLeft()
        return
    RunSteps(ANT_START)
    FinishTurn(), Steer("")
    if !StartAnts()
        return AntFailed("couldn't start the Ant Challenge")
    if (got = "full")                   ; you had 10, so this used one of yours. Get the free one right after
        AntIni("owed", 1), AntNext(0)
    AntIni("works", 1), AntIni("fails", 0)
    FightAnts()
}
AntFailed(why) {
    n := AntFails() + 1, AntIni("fails", n)
    AntNext(Max(AntWait(), 60 * Min(n, 6)))
    Status("Ants: " why), Snapshot("no-ants")
}
; What the prompt at the top says. e: is there something to press?
; say: free, cooldown, full, none, tickets, or "" if we can't tell.
AntPrompt() {
    UpdateWindow()
    out := {e: SeesPrompt("e_button"), say: "", text: ""}
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 40 "|420|85")
    try for line in OcrLines(bmp, 0)
        out.text .= line.text " "
    Gdip_DisposeImage(bmp)
    text := out.text
    if (out.e && (RegExMatch(text, "i)\b(buy|cost|[1il][0o])\b") || (StrLen(text) > 5 && (Near(text, "Ticket") <= 2 || Near(text, "Purchase") <= 2))))
        out.say := "tickets"
    else if (SeesPrompt("passcooldown") || RegExMatch(text, "i)\bfree\b"))      ; that picture is the word "Free"
        out.say := out.e ? "free" : "cooldown"
    if out.e
        return out
    if (SeesPrompt("passfull") || (StrLen(text) > 6 && Near(text, "already") <= 1))
        out.say := "full"
    else if SeesPrompt("passnone")
        out.say := "none"
    return out
}
; Returns taken, full, cooldown or lost.
TakeAntPass() {
    p := 0, pressed := false
    loop 5 {
        Wait(400), p := AntPrompt()
        if pressed {                    ; make sure it worked
            if (p.e && p.say = "free")
                Tap("e", 100)
            Status("Got a free Ant Pass"), Wait(500)
            return "taken"
        }
        if (p.e && p.say = "free")
            Tap("e", 100), pressed := true, Wait(800)
        else if (!p.e && (p.say = "full" || p.say = "cooldown"))
            return p.say
    }
    Log("Ants: expected the free pass, but " (p.e ? "this prompt says `"" p.text "`", so I didn't press it" : "there's no prompt here"))
    Snapshot("ant-pass")
    return "lost"
}
StartAnts() {
    loop 5 {
        Wait(400), p := AntPrompt()
        if (p.e && p.say != "tickets" && p.say != "free" && StrLen(RegExReplace(p.text, "[^A-Za-z]")) >= 6) {
            Tap("e", 100)
            return true
        }
        if (!p.e && p.say = "none")
            break
    }
    Log("Ants: can't start, " (p.e ? "this prompt says `"" p.text "`"" : p.say = "none" ? "no Ant Pass" : "no prompt here"))
    return false
}
FightAnts() {
    Status("Fighting ants")
    Wait(500)
    if (S["SprinklerKey"] != "" && S["SprinklerKey"] != "0" && S["Sprinkler"] != "None")
        Send S["SprinklerKey"]
    Move("s", 9), Move("wd", 3), Move("w", 1), Steer("")
    HoldMouse()
    t0 := A_TickCount, paused := PausedMs, kept := false
    while (!kept && A_TickCount - t0 - PausedMs + paused < 315000)
        Wait(1000), Stat.pct := PollenPct(), kept := KeepAmulet()
    LetGo()
    Log("Ants: done after " Round((A_TickCount - t0) / 1000) " s" (kept ? ", kept the old amulet" : ", no amulet question"))
    Snapshot("ants-done")
    t0 := A_TickCount                   ; pollen from here turns into honey by itself, so wait for the last bit
    while (PollenPct() >= 1 && A_TickCount - t0 < 15000)
        Wait(300)
}
; ---------------------------------------------------------------- the amulet question
; Where the Keep button is, or 0. x and y are its top left letter.
FindKeep() {
    UpdateWindow()
    x0 := windowWidth // 2 - 250, spot := 0
    bmp := Grab(windowX + x0 "|" windowY "|500|" windowHeight)
    if (Gdip_ImageSearch(bmp, bitmaps["keep"], &pos, , , , , 2, , 2) = 1)
        at := StrSplit(pos, ","), spot := {x: x0 + Integer(at[1]), y: Integer(at[2]) + 10}
    else if (UiSize != 1)               ; resized letters look a little different, so read them
        try for line in OcrLines(bmp, 0)
            if (!spot && RegExMatch(line.text, "i)^\W*keep\b"))
                spot := {x: x0 + Round(line.x), y: Round(line.y + line.h / 2)}
    Gdip_DisposeImage(bmp)
    return spot
}
; Presses Keep until the question is gone. Never touches Replace. True if it was there.
KeepAmulet() {
    if !FindKeep()
        return false
    LetGo()
    Status("Keeping your old amulet")
    loop 10 {
        PointAt(350, offsetY + 100), Wait(250)
        if !(spot := FindKeep())
            break
        PointAt(spot.x + 10, spot.y), Wait(200)
        Click Round((spot.x + 10) * UiSize), Round(spot.y * UiSize)     ; moves there again, in case you moved the mouse
        Wait(300)
    }
    PointAt(350, offsetY + 100)
    return true
}
