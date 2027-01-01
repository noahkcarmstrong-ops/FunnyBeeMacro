; For testing in the real game: goes through the zones, a small bag each, and writes down how every trip went. Only when
; settings.ini says so: [Test] tour=Sunflower,Rose (or * for all you can enter), sellat=6
global Tour := {list: [], at: 1, t0: 0, good: 0, bad: 0}
; New files while testing: go on with those after selling, nobody has to press anything.
TourFresh() {
    static first := FileStamp()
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
    global SELL_AT := want = "" ? 95 : Number(IniRead(INI, "Test", "sellat", "6"))
    if (want = "*") {
        for name, place in PLACES
            (place.bees <= bees) && Tour.list.Push(name)
    } else
        for name in StrSplit(want, ",", " ")
            (PLACES.Has(name)) && Tour.list.Push(name)
    if (Tour.list.Length && A_Args.Length)
        Tour.at := Max(1, Min(Tour.list.Length, Integer("0" IniRead(INI, "Test", "at", 1))))
    if Tour.list.Length
        Log("Tour through " Tour.list.Length " zones, selling at " SELL_AT "%")
}
TourNext(ok, why := "") {
    if !Tour.list.Length
        return
    if (why ~= "^4 failed")             ; already counted
        return
    if (ok && GaveUp.Length && GaveUp[GaveUp.Length] > Tour.t0)
        ok := false, why := "gave up the bag on the way"
    ok ? Tour.good++ : Tour.bad++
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
    IniDelete file, "Test", "do"
    Log("Asked by settings.ini to " what)
    if (what = "stop")
        return Running && StopMacro("Stopped")
    if Running
        return
    try WinActivate(S["Target"]), WinWaitActive(S["Target"], , 3)
    SetTimer(() => StartMacro(what = "here"), -200)
}
