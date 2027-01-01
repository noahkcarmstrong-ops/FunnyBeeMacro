; For testing in the real game: goes through the zones, a small bag each, and writes down how every trip went. Only when
; settings.ini says so: [Test] tour=Sunflower,Rose (or * for all you can enter), sellat=6
global JoinFirst := false               ; do=join: go to your own server first, then start
global MissedAt := -1
global FirstStamp := FileStamp()        ; the files this copy was started with
global Tour := {list: [], at: 1, t0: 0, good: 0, bad: 0}
; New files while testing: go on with those after selling, nobody has to press anything.
TourFresh() {
    static first := FirstStamp
    if (!Tour.list.Length || (now := FileStamp()) = first || PollenPct() != 0)
        return
    Sleep 3000
    if (now != FileStamp() || RunWait(ENGINE ' /ErrorStdOut /validate "' A_ScriptFullPath '"', , "Hide"))
        return
    Log("Testing goes on with the new files"), ReleaseAll(), IniWrite(Tour.at, INI, "Test", "at")
    Restart(true)
}
TourStart() {
    TourFresh()
    Tour.list := [], Tour.at := 1, Tour.good := Tour.bad := 0, Tour.t0 := A_TickCount
    want := IniRead(INI, "Test", "tour", ""), bees := Integer(IniRead(INI, "App", "bees", "0") || 0)
    global SELL_AT := want = "" ? SellAt() : Number(IniRead(INI, "Test", "sellat", "6"))
    if (want = "*") {
        for name, place in PLACES
            (place.bees <= bees) && Tour.list.Push(name)
    } else
        for name in StrSplit(want, ",", " ")
            (PLACES.Has(name) && CanEnter(name)) && Tour.list.Push(name)
    if (Tour.list.Length && A_Args.Length)
        Tour.at := Max(1, Min(Tour.list.Length, Integer("0" IniRead(INI, "Test", "at", 1))))
    if Tour.list.Length
        Log("Tour through " Tour.list.Length " zones, selling at " SELL_AT "%")
}
; Something went wrong. One line in logs\mistakes.txt, and a picture that no later mistake writes over, so nobody has to sit and watch
Mistake(why) {
    static last := "", at := 0
    if (why = last && A_TickCount - at < 20000)
        return
    last := why, at := A_TickCount, name := "mistake-" FormatTime(, "MMdd-HHmmss")
    try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " VERSION "  " Stat.field "  " Round(PollenPct()) "%  " why "  " name ".jpg`n", A_ScriptDir "\logs\mistakes.txt")
    try {
        old := []                       ; the newest 60 are enough
        loop files A_ScriptDir "\logs\mistake-*.jpg"
            old.Push(A_LoopFileFullPath)
        loop old.Length - 60
            FileDelete(old[A_Index])
        Snapshot(name)
    }
}
TourNext(ok, why := "") {
    if !Tour.list.Length
        return
    if (why ~= "^4 failed")             ; already counted
        return
    if (ok && GaveUp.Length && GaveUp[GaveUp.Length] >= Tour.t0 - 5)
        ok := false, why := "gave up the bag on the way"
    if (ok && MissedAt > Tour.t0)       ; it got home, but not on the way it was meant to
        ok := false, why := "missed, then found its way"
    if (ok && Rescues.Length && Rescues[Rescues.Length] >= Tour.t0)
        ok := false, why := "needed a rescue"
    ok ? Tour.good++ : Tour.bad++
    if !ok
        Mistake("bad trip: " why)
    Log("Tour " Tour.list[Tour.at] ": " (ok ? "good" : "BAD " why) ", " Round((A_TickCount - Tour.t0) / 1000) " s. So far " Tour.good " good, " Tour.bad " bad")
    Log("Size of " Tour.list[Tour.at] " seen: " SizeSeen())
    Tour.at := Mod(Tour.at, Tour.list.Length) + 1, Tour.t0 := A_TickCount
}
; A helper on this PC starts and stops the tests through settings.ini: [Test] do=start, here or stop. Nobody has to press anything.
SetTimer TourOrders, 2000
TourOrders() {
    static file := A_ScriptDir "\settings.ini"
    what := IniRead(file, "Test", "do", "")
    if (what = "")
        return
    if (what = "empty") {               ; start once everything in the bag is honey, and not a moment sooner
        static full := false, none := 0, told := 0
        if (Running || !(hwnd := WinExist(S["Target"])) || S["BarY"] = "")
            return none := 0
        WinGetClientPos &x, &y, &w, , hwnd
        px := x + w // 2, py := y + S["BarY"]
        if (DllCall("GetAncestor", "ptr", DllCall("WindowFromPoint", "int64", (py << 32) | (px & 0xFFFFFFFF), "ptr"), "uint", 2, "ptr") != hwnd)
            return none := 0            ; something is in front of it, so that isn't the bag we're reading
        bag := PollenPct()
        if (A_TickCount - told > 15000)
            told := A_TickCount, Log("Waiting for an empty bag: " bag "%")
        full := full || bag > 1, none := bag >= 0 && bag < 0.5 ? none + 1 : 0
        if (none < (full ? 4 : 15))
            return
        full := false, none := 0
    }
    IniDelete file, "Test", "do"
    Log("Asked by settings.ini to " what)
    if (what = "stop")
        return Running && StopMacro("Stopped")
    if Running
        return
    global JoinFirst := what = "join"
    try WinActivate(S["Target"]), WinWaitActive(S["Target"], , 3)
    SetTimer(() => StartMacro(what = "here"), -200)
}
