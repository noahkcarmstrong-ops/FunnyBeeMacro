; Updates itself. Every 15 seconds it asks GitHub which version is the newest. If there's a newer one, the changed files
; get downloaded in the background and checked (complete, exactly as published, and the new version really starts).
; Then they're swapped in: right away when the macro is stopped, or at the hive after selling, and then it goes on.
; Your settings, logs and learned things are never touched.
; FunnyBeeMacro.exe has its own starter packed inside. "/script" tells it to run the macro's files instead.
global ENGINE := '"' A_AhkPath '"' (DllCall("FindResource", "ptr", 0, "str", "PACK", "ptr", 10, "ptr") ? " /script" : "")
Restart(goOn := false) {
    Run ENGINE ' /restart "' A_ScriptFullPath '"' (goOn ? " /start" : ""), A_ScriptDir
    ExitApp
}
global REPO := "noahkcarmstrong-ops/FunnyBeeMacro"
; step: refs (which version is newest), list (its files), file (getting them). got: all here, waiting for a good moment
global Upd := {req: 0, step: "", list: [], at: 0, version: "", sha: "", seen: "", got: false, since: 0, last: 0, bad: "", said: "", state: "", trouble: false, badAt: 0, way: 1, tried: 0, plain: false}

StartUpdates() {
    Log("Started version " VERSION " from " A_ScriptDir)
    old := IniRead(INI, "App", "updated", "")
    if (old != "") {
        IniDelete INI, "App", "updated"
        Log("Updated from " old " to " VERSION)
        if (A_Args.Length && A_Args[1] = "/start")
            SetTimer TellLater, 5000        ; in the middle of a run: no popup over the field, you see it when it's done
        else
            SetTimer(() => Tell("Updated to " VERSION "! " NEWS), -900)
    }
    SetTimer(() => CheckUpdate(), -2500)
    SetTimer UpdateClock, 2000
}
TellLater() {
    static ran := false
    if Running
        ran := true
    else if (ran || A_TickCount - Upd.last > 60000)
        SetTimer(TellLater, 0), Tell("Updated to " VERSION "! " NEWS)
}
; Every 15 seconds, and right away when you open the menu or stop.
UpdateClock() {
    static ran := false
    Critical
    if (Upd.got && !Running)
        InstallUpdate()
    if (ran && !Running || A_TickCount - Upd.last > 15000)
        CheckUpdate()
    ran := Running
}
CheckUpdate() {
    if (Upd.step != "" || Upd.got || A_TickCount - Upd.last < 5000 && Upd.last)
        return
    if (Upd.way > 1 && A_TickCount - Upd.tried > 1800000)        ; now and then see if the better ones work again
        Upd.way := 1
    if (Upd.trouble)
        Upd.way := Mod(Upd.way, 5) + 1
    Upd.trouble := false, Upd.last := A_TickCount
    AskWay(Upd.way)
}
; Five ways to ask which version is newest. Some get refused on some PCs (on Noah's the page of way 3 always said 404), so a refused one goes
; straight on to the next, and the one that worked is asked first from then on. Only the last can be old, 5 minutes at most
AskWay(way) {
    static apiAt := 0
    if (way = 1)
        Upd.tried := A_TickCount
    if (way = 4) {                      ; 60 times an hour at most
        if (apiAt && A_TickCount - apiAt < 90000)
            way := 5
        else
            apiAt := A_TickCount
    }
    Upd.way := way
    switch way {
        case 1: Upd.step := "refs", Fetch("https://github.com/" REPO "/info/refs?service=git-upload-pack", , true)
        case 2: Upd.step := "feed", Fetch("https://github.com/" REPO "/commits/main.atom?t=" A_TickCount, , true)
        case 3: Upd.step := "refs", Fetch("https://github.com/" REPO "/info/refs?service=git-upload-pack&t=" A_TickCount)
        case 4: Upd.step := "api", Fetch("https://api.github.com/repos/" REPO "/commits/main?t=" A_TickCount, "application/vnd.github.sha")
        default: Upd.sha := "main", Upd.step := "list", Fetch(RawUrl("latest.txt?" A_TickCount))
    }
}
PlainDone() {                           ; not every PC answers the first question right
    try if Upd.req.WaitForResponse(0)
        return true
    try return Upd.req.Status > 0       ; can't be read before the answer is here
    return false
}
NextWay(why) {
    static said := ""
    if !InStr(said, "|" Upd.way why)
        said .= "|" Upd.way why, Log("Update check: way " Upd.way " doesn't work here (" why "), trying the next")
    if (Upd.way >= 5)
        return EndUpdate("GitHub said " why)
    AskWay(Upd.way + 1)
}
Asking() => Upd.step = "refs" || Upd.step = "feed" || Upd.step = "api"
RawUrl(path) => "https://raw.githubusercontent.com/" REPO "/" Upd.sha "/" path      ; from exactly that version, so files never mix
Fetch(url, accept := "", plain := false) {
    try {
        Upd.plain := plain              ; plain: asks exactly like git does, without the browser's cookies and settings
        Upd.req := ComObject(plain ? "WinHttp.WinHttpRequest.5.1" : "Msxml2.XMLHTTP.6.0")
        Upd.req.Open("GET", url, true)  ; true: don't wait for it
        if plain
            Upd.req.SetRequestHeader("User-Agent", "git/2.45.0")
        if (accept != "")
            Upd.req.SetRequestHeader("Accept", accept)
        try Upd.req.SetRequestHeader("Cache-Control", "no-cache")
        Upd.req.Send(), Upd.since := A_TickCount
        SetTimer UpdateStep, 100
    } catch Error as e
        Asking() ? SetTimer(() => NextWay("no connection"), -50) : EndUpdate("no connection, " e.Message)
}
EndUpdate(why := "") {
    if (why != "" && why != Upd.said)   ; the same trouble only once, not every minute
        Log("Update: " why), Upd.said := why
    if (why = "")
        Upd.said := ""
    Upd.trouble := why != ""
    Upd.state := why = "" ? "up to date" : "couldn't check for updates"
    SetTimer UpdateStep, 0
    Upd.req := 0, Upd.step := ""
}
UpdateStep() {
    Critical                            ; or the menu's animation keeps pushing this back
    if !Upd.req
        return EndUpdate()
    try done := Upd.plain ? PlainDone() : Upd.req.readyState = 4
    catch {
        SetTimer UpdateStep, 0
        return Asking() ? NextWay("no connection") : EndUpdate("no internet")
    }
    if !done {
        if (A_TickCount - Upd.since > (Asking() ? 8000 : 30000)) {
            SetTimer UpdateStep, 0
            Asking() ? NextWay("no answer") : EndUpdate("GitHub doesn't answer")
        }
        return
    }
    SetTimer UpdateStep, 0
    try {
        if (Upd.req.Status != 200)
            return Asking() ? NextWay(Upd.req.Status) : EndUpdate("GitHub said " Upd.req.Status)
        if (Upd.step = "refs")
            ReadRefs(Upd.req.ResponseBody)
        else if (Upd.step = "feed")
            RegExMatch(Upd.req.ResponseText, "Commit/([0-9a-f]{40})", &m) ? Newest(m[1]) : NextWay("unreadable")
        else if (Upd.step = "api")
            RegExMatch(Upd.req.ResponseText, "^[0-9a-f]{40}$", &m) ? Newest(m[0]) : NextWay("unreadable")
        else if (Upd.step = "list")
            ReadList(Upd.req.ResponseText)
        else
            KeepFile(Upd.req.ResponseBody)
    } catch Error as e
        EndUpdate(e.Message)
}
ReadRefs(body) {
    size := body.MaxIndex() + 1, text := Buffer(size + 1, 0)
    DllCall("RtlMoveMemory", "ptr", text, "ptr", NumGet(ComObjValue(body), 8 + A_PtrSize, "ptr"), "uptr", size)
    loop size                           ; there's an empty byte in the middle, that would end the text there
        if !NumGet(text, A_Index - 1, "uchar")
            NumPut("uchar", 32, text, A_Index - 1)
    if !RegExMatch(StrGet(text, size, "CP0"), "([0-9a-f]{40}) refs/heads/main\b", &m)
        return NextWay("unreadable")
    Newest(m[1])
}
Newest(sha) {
    if (sha = Upd.seen)                 ; nothing happened since last time
        return EndUpdate()
    Upd.sha := sha, Upd.step := "list", Fetch(RawUrl("latest.txt"))
}
ReadList(text) {
    rows := StrSplit(Trim(text, " `r`n"), "`n", "`r"), v := RegExMatch(rows[1], "^version (\d+(?:\.\d+)+)$", &m) ? m[1] : ""
    if (v = "")
        return EndUpdate("the list looks wrong, skipped")
    static told := ""
    if (told != v VERSION)
        told := v VERSION, Log("Update check: newest is " v " (" SubStr(Upd.sha, 1, 7) ", way " Upd.way "), this is " VERSION)
    if (VerCompare(v, VERSION) <= 0 || v = Upd.bad && A_TickCount - Upd.badAt < 600000) {
        Upd.seen := Upd.sha = "main" ? "" : Upd.sha
        return EndUpdate()
    }
    Upd.version := v, Upd.list := [], Upd.at := 0
    if DirExist(A_ScriptDir "\update")
        DirDelete A_ScriptDir "\update", true
    DirCreate A_ScriptDir "\update\lib"
    for i, row in rows {
        if (i = 1 || row = "")
            continue
        ; only the macro's own files, nothing else on your PC
        if !RegExMatch(row, "^([0-9a-f]{64}) (FunnyBeeMacro\.ahk|LICENSE\.md|lib/[\w-]+\.(?:ahk|ini|txt))$", &m)
            return EndUpdate("the list looks wrong, skipped")
        file := StrReplace(m[2], "/", "\"), mine := A_ScriptDir "\" file
        if (FileExist(mine) && FileHash(mine) = m[1])
            FileCopy mine, A_ScriptDir "\update\" file
        else
            Upd.list.Push({path: m[2], file: file, hash: m[1]})
    }
    Log("Update: version " v " is out, getting " Upd.list.Length " files")
    static popped := ""
    if (popped != v)                      ; not again with every retry
        popped := v, Tell("Version " v " is out! Getting it now.")
    NextFile()
}
NextFile() {
    if (++Upd.at > Upd.list.Length) {
        Upd.got := true, EndUpdate()
        Log("Update: version " Upd.version " is here" (Running ? ", it goes in at the next calm moment" : ""))
        Upd.state := Upd.version " goes in " (Running ? "in a moment" : "now")
        return
    }
    Upd.state := "getting " Upd.version ", " Round((Upd.at - 1) / Upd.list.Length * 100) "%"
    Upd.step := "file", Fetch(RawUrl(Upd.list[Upd.at].path))
}
KeepFile(body) {
    item := Upd.list[Upd.at], to := A_ScriptDir "\update\" item.file
    out := FileOpen(to, "w"), out.RawWrite(NumGet(ComObjValue(body), 8 + A_PtrSize, "ptr"), body.MaxIndex() + 1), out.Close()
    if (FileHash(to) != item.hash)
        return EndUpdate(item.path " didn't arrive right, trying again later")
    NextFile()
}
; Puts the new version in and starts it. again: we're in the middle of a run, standing at the hive with an empty bag.
InstallUpdate(again := false, place := 0) {
    if (!Upd.got || !again && (Running || Ui.edit || Ui.anim))
        return
    if !again
        Critical
    if place
        Steer(""), Wait(60), Track(0), ReleaseAll()
    Upd.got := false, code := 1
    try code := RunWait(ENGINE ' /ErrorStdOut /validate "' A_ScriptDir '\update\FunnyBeeMacro.ahk"', , "Hide")
    if (code != 0) {
        Upd.bad := Upd.version, Upd.badAt := A_TickCount, place && HoldMouse()
        return EndUpdate("version " Upd.version " doesn't start here, so I keep this one")
    }
    SetTimer SelfUpdate, 0
    try {
        for sub in ["lib\", ""]         ; the main file last
            loop files A_ScriptDir "\update\" sub "*.*"
                FileCopy A_LoopFileFullPath, A_ScriptDir "\" sub A_LoopFileName, true
        DirDelete A_ScriptDir "\update", true
    } catch Error as e {
        SetTimer SelfUpdate, 3000       ; what did get copied is fine to use, the rest comes with the next try
        return EndUpdate("couldn't swap the files, " e.Message)
    }
    IniWrite VERSION, INI, "App", "updated"
    if again {
        ReleaseAll()
        text := (A_TickCount - Stat.start) "|" Stat.bags "|" Stat.tokens "|" ZoneField "|" ZoneSure "|"
        if place                        ; in the middle of a field: where we stand and how the camera looks, so it goes on from right here
            text .= Stat.field "|" Round(PosX, 2) "|" Round(PosY, 2) "|" Cam "|" RouteCam "|" Tilt "|" CameBy "|" NoWayHome
        IniWrite text, INI, "App", "resume"
    }
    Restart(again)
}
; After an update in the middle of a run, the time and bags count on.
Resume() {
    if ((was := IniRead(INI, "App", "resume", "")) = "")
        return
    IniDelete INI, "App", "resume"
    if (A_Args.Length && A_Args[1] = "/start") {
        p := StrSplit(was, "|"), Stat.start -= Integer(p[1]), Stat.bags := Integer(p[2]), Stat.tokens := Integer(p[3])
        if (p.Length >= 5)
            global ZoneField := p[4], ZoneSure := p[5] = "1"
        if (p.Length >= 13 && PLACES.Has(p[6]))
            global GoOn := p
        Log("Going on after the update" (GoOn ? ", right here in " p[6] : ""))
    }
}
FileHash(path) {                        ; SHA-256
    data := FileRead(path, "RAW"), out := Buffer(32)
    DllCall("bcrypt\BCryptOpenAlgorithmProvider", "ptr*", &alg := 0, "wstr", "SHA256", "ptr", 0, "uint", 0)
    DllCall("bcrypt\BCryptCreateHash", "ptr", alg, "ptr*", &h1 := 0, "ptr", 0, "uint", 0, "ptr", 0, "uint", 0, "uint", 0)
    DllCall("bcrypt\BCryptHashData", "ptr", h1, "ptr", data, "uint", data.Size, "uint", 0)
    DllCall("bcrypt\BCryptFinishHash", "ptr", h1, "ptr", out, "uint", 32, "uint", 0)
    DllCall("bcrypt\BCryptDestroyHash", "ptr", h1), DllCall("bcrypt\BCryptCloseAlgorithmProvider", "ptr", alg, "uint", 0)
    text := ""
    loop 32
        text .= Format("{:02x}", NumGet(out, A_Index - 1, "uchar"))
    return text
}
; The new version takes over in the middle of the field, exactly where the old one stood.
global GoOn := 0
GoOnHere() {
    global GoOn, Here, PosX, PosY, Cam, RouteCam, Tilt, CameBy, NoWayHome, ViewKnown := true, AtHome := false, FixCount := -1, SpeedFix := SpeedFixes[OnBear]
        , Tracks := [], Target := 0, Foes := [], CamTime := A_TickCount
    p := GoOn, GoOn := 0
    Stat.field := p[6], Here := PLACES[p[6]], PosX := Number(p[7]), PosY := Number(p[8]), Cam := Integer(p[9]), RouteCam := Integer(p[10])
    Tilt := Integer(p[11]), CameBy := p[12], NoWayHome := p[13] = "1"
    Flower.at := Env.at := A_TickCount, Flower.x := PosX, Flower.y := PosY       ; the old version knew this spot, so we do too
    HoldMouse()
    loop 4
        LookAround(), Wait(40)
    EnvPlace("After the update")
    return FarmAndSell()
}
