; The macro's side of the token AI (lib\Eyes.ahk): downloads it once, starts it, hands it pictures and turns its
; answers into spots in the field. Without it, or until it's here, the old token brain (lib\Tokens.ahk) does the work.
global EYES_URL := "https://raw.githubusercontent.com/" REPO "/230104dd9015fffea6303e1f1177c37e9cb4006a/"
global EYES := [{file: "DirectML.dll", size: 18527776, hash: "b73972115320e906a49602f2027a3266622881b0d325ba685e0f165a9482a8d7"}
    , {file: "onnxruntime.dll", size: 21111832, hash: "302c69f9779d63ef4ab90316e59444c4acbaca7fe3455020d79d10bcfcb00715"}
    , {file: "tokens.onnx", size: 12998111, hash: "0dacd29b7c8883a19b86ff8898c6e208e2fb17a704ecc5c7f8cd421f5581d8f3"}]
global Sight := {on: false, mem: 0, event: 0, pid: 0, pose: 0, sent: 0, lag: 0, tries: 0, req: 0, at: 0, asked: 0, told: "", state: "", frames: 0, ms: 0}
; What the AI can name. How long each lies there is from the wiki, what it's worth is what top players go for.
global SIGHT_KINDS := ["Blue Boost", "Red Boost", "Focus", "Haste", "Precise", "Bear Morph", "Inspire", "Baby Love", "Token Link", "Melody"
    , "Bomb", "Honey", "Treat", "Ability", "Target", "Coconut", "Bubble", "Flame"]
global SIGHT_LIFE := Map("Blue Boost", 4, "Red Boost", 4, "Focus", 4, "Haste", 4, "Bomb", 4, "Token Link", 4, "Honey", 10, "Treat", 10)
ValueKinds()
ValueKinds() {
    for kind, value in Map("Blue Boost", 2.4, "Red Boost", 2.4, "Precise", 4, "Bear Morph", 2.4, "Inspire", 2.8, "Baby Love", 3.6
        , "Token Link", 4, "Melody", 3, "Treat", 1.4, "Target", 4, "Coconut", 2)
        WORTH[kind] := value
}

StartSight() {
    SetTimer SightClock, 1500
    OnExit((*) => Sight.pid && ProcessExist(Sight.pid) ? (ProcessClose(Sight.pid), 0) : 0)
}
SightClock() {
    static since := 0
    Critical
    if Sight.req                        ; downloading
        return
    if !Sight.pid {
        if !HaveEyes()
            return !Running && GetEyes()
        if (Sight.tries >= 3 || A_TickCount - since < 8000 && since)
            return
        since := A_TickCount, Sight.tries++
        return OpenEyes()
    }
    kind := NumGet(Sight.mem, 40, "int"), text := SubStr(RegExReplace(StrGet(Sight.mem + 3200, "UTF-8"), "\s+", " "), 1, 160)
    if (kind > 0 && !Sight.on) {
        Sight.on := true, Sight.state := "", Sight.pose := 0
        Log("Token AI is on, using the " (kind = 1 ? "graphics card" : "processor") (text != "" ? " (" text ")" : ""))
    } else if (kind = 2 && Sight.on = 1 && InStr(text, "other answers"))
        Sight.on := 2, Log("Token AI moved to the processor: " text)
    if (kind < 0 || !ProcessExist(Sight.pid) || (Sight.pose && NumGet(Sight.mem, "int") = 1 && A_TickCount - Sight.sent > 6000)) {
        Log("Token AI stopped" (text != "" ? ": " text : "") ". Using the old way to see tokens" (Sight.tries < 3 ? " until it's back" : ""))
        try ProcessClose(Sight.pid)
        Sight.on := false, Sight.pid := 0, Sight.pose := 0, Sight.lag := 0
    }
}
HaveEyes() {
    for f in EYES
        if (!FileExist(A_ScriptDir "\eyes\" f.file) || FileGetSize(A_ScriptDir "\eyes\" f.file) != f.size)
            return false
    return true
}
GetEyes() {
    if (Upd.step != "" || Upd.got || Sight.asked && A_TickCount - Sight.asked < 60000)
        return
    if !DirExist(A_ScriptDir "\eyes")
        DirCreate A_ScriptDir "\eyes"
    if (Sight.told = "")
        Sight.told := "1", Tell("Getting the new token AI. It's 53 MB, just this once.")
    Sight.asked := A_TickCount
    for f in EYES {
        path := A_ScriptDir "\eyes\" f.file
        if (FileExist(path) && FileGetSize(path) = f.size)
            continue
        Sight.at := A_Index, Sight.state := "getting the token AI, " A_Index " of " EYES.Length
        try {
            Sight.req := ComObject("Msxml2.XMLHTTP.6.0")
            Sight.req.Open("GET", EYES_URL f.file, true), Sight.req.Send()
            SetTimer EyesStep, 200
        } catch as e
            EyesFailed(e.Message)
        return
    }
}
EyesFailed(why) {
    static last := ""
    SetTimer EyesStep, 0
    Sight.req := 0, Sight.state := "couldn't get the token AI, trying again"
    if (why != last)
        Log("Token AI: " (last := why))
}
EyesStep() {
    Critical
    f := EYES[Sight.at]
    try {
        if (Sight.req.readyState != 4)
            return A_TickCount - Sight.asked > 600000 ? EyesFailed("too slow") : 0
        if Running                      ; saving it takes a moment, not while walking
            return
        SetTimer EyesStep, 0
        if (Sight.req.Status != 200)
            return EyesFailed("GitHub said " Sight.req.Status)
        body := Sight.req.ResponseBody, path := A_ScriptDir "\eyes\" f.file
        out := FileOpen(path ".part", "w"), out.RawWrite(NumGet(ComObjValue(body), 8 + A_PtrSize, "ptr"), body.MaxIndex() + 1), out.Close()
        if (FileHash(path ".part") != f.hash) {
            FileDelete path ".part"
            return EyesFailed(f.file " didn't arrive right")
        }
        FileMove path ".part", path, true
        Sight.req := 0, Sight.asked := 0, Sight.state := ""
        if HaveEyes()
            Log("Token AI is here")
    } catch as e
        EyesFailed(e.Message)
}
OpenEyes() {
    static name := "FunnyBeeEyes" DllCall("GetCurrentProcessId"), size := 4096 + 3840 * 2160 * 4
    if !Sight.mem {
        map := DllCall("CreateFileMapping", "ptr", -1, "ptr", 0, "uint", 4, "uint", 0, "uint", size, "str", name, "ptr")
        Sight.mem := map ? DllCall("MapViewOfFile", "ptr", map, "uint", 0xF001F, "uint", 0, "uint", 0, "uptr", 0, "ptr") : 0
        Sight.event := DllCall("CreateEvent", "ptr", 0, "int", 0, "int", 0, "str", name "e", "ptr")
        if !Sight.mem
            return Log("Token AI: no memory for it")
    }
    DllCall("RtlZeroMemory", "ptr", Sight.mem, "uptr", 4096)
    try Run ENGINE ' "' A_ScriptDir '\lib\Eyes.ahk" ' name " " DllCall("GetCurrentProcessId"), A_ScriptDir, "Hide", &pid
    catch as e
        return Log("Token AI: " e.Message)
    Sight.pid := pid
}
; Give it this picture if it's free, and remember where we stood when it was taken.
ShowEyes(scan0, stride, seen, hints) {
    if (Sight.pose || stride < windowWidth * 4 || windowWidth * windowHeight > 3840 * 2160)
        return
    DllCall("RtlMoveMemory", "ptr", Sight.mem + 4096, "ptr", scan0, "uptr", stride * windowHeight)
    Sight.pose := {x: seen.x, y: seen.y, vx: seen.vx, vy: seen.vy, at: A_TickCount, lens: Lens.Clone(), w: windowWidth, h: windowHeight, cam: Cam, field: Here, tilt: Tilt, hints: hints}
    Sight.sent := A_TickCount
    NumPut("int", 1, "int", windowWidth, "int", windowHeight, "int", stride, Sight.mem)
    DllCall("SetEvent", "ptr", Sight.event)
}
; The answer to the last picture as spots in the field, or 0 if it's still looking.
AskEyes() {
    if (!Sight.pose || NumGet(Sight.mem, "int") != 2)
        return 0
    NumPut("int", 0, Sight.mem)
    p := Sight.pose, Sight.pose := 0, list := [], L := p.lens
    if (p.cam != Cam || p.field != Here || p.tilt != Tilt)
        return 0                        ; the camera turned since then
    Sight.lag := Sight.lag ? Sight.lag * 0.8 + (A_TickCount - p.at) * 0.2 : A_TickCount - p.at
    Sight.tries := 0, Sight.frames++, Sight.ms := NumGet(Sight.mem, 20, "float")
    loop NumGet(Sight.mem, 16, "int") {
        o := Sight.mem + 64 + (A_Index - 1) * 24
        x := NumGet(o, "int") / 16, y := NumGet(o, 4, "int") / 16, w := NumGet(o, 8, "int") / 16, h := NumGet(o, 12, "int") / 16
        kind := SIGHT_KINDS[NumGet(o, 16, "int") + 1], sure := NumGet(o, 20, "int") / 1000
        if (y < offsetY + 130 || y > p.h - 75 && Abs(x - p.w / 2) < 320 || !WORTH.Has(kind))      ; the game's own buttons
            continue
        ; from the picture to the field: the middle of a token floats 0.7 tiles up
        yn := (y - p.h / 2) / L.f, z := (L.up - 0.7) / Max(0.12, L.s + yn * L.c)
        side := (x - p.w / 2) / L.f * z, ahead := (z - (L.up - 0.7) * L.s) / L.c - L.back
        spot := {x: p.x + side, y: p.y + ahead, side: side, ahead: ahead, px: x, py: y, kind: kind, sure: sure, radius: h / 2, wide: w / 2 / L.f * z, tall: h / 2 / L.f * z}
        if (Abs(spot.x) > Here.wide + 0.4 || Abs(spot.y) > Here.long + 0.4 || spot.tall > 1.6)
            continue
        if (kind = "Ability")           ; it doesn't know Tabby Love by name, the old brain does
            for hint in p.hints
                if (hint.kind = "Tabby" && Abs(hint.px - x) < h * 0.6 && Abs(hint.py - y) < h * 0.6)
                    spot.kind := "Tabby"
        list.Push(spot)
    }
    list.at := p.at, list.vx := p.vx, list.vy := p.vy
    return list
}
