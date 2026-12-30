; Updates itself. Every few minutes it looks at one small file online. If there's a newer version, the
; changed files get downloaded in the background, checked (complete, exactly as published, and the new
; version really starts), and only then swapped in, never while the macro is working.
; Your settings, logs and learned things are never touched.
; FunnyBeeMacro.exe has its own starter packed inside. "/script" tells it to run the macro's files instead.
global ENGINE := '"' A_AhkPath '"' (DllCall("FindResource", "ptr", 0, "str", "PACK", "ptr", 10, "ptr") ? " /script" : "")
Restart() {
    Run ENGINE ' /restart "' A_ScriptFullPath '"', A_ScriptDir
    ExitApp
}
global UPDATE_URL := "https://raw.githubusercontent.com/noahkcarmstrong-ops/FunnyBeeMacro/main/"
global Upd := {req: 0, step: "", list: [], at: 0, version: "", ready: false, since: 0, bad: ""}

StartUpdates() {
    old := IniRead(INI, "App", "updated", "")
    if (old != "") {
        IniDelete INI, "App", "updated"
        Tell("Updated! You're on version " VERSION " now.")
    }
    SetTimer(() => CheckUpdate(), -4000)
    SetTimer CheckUpdate, 600000        ; every 10 minutes
}
CheckUpdate() {
    if (Upd.step != "" || Upd.ready)
        return
    Upd.step := "list", Fetch("latest.txt?" A_TickCount)
}
Fetch(path) {
    try {
        Upd.req := ComObject("Msxml2.XMLHTTP.6.0")
        Upd.req.Open("GET", UPDATE_URL StrReplace(path, " ", "%20"), true)      ; true: don't wait for it
        Upd.req.Send(), Upd.since := A_TickCount
        SetTimer UpdateStep, 150
    } catch
        EndUpdate()
}
EndUpdate(why := "") {
    if (why != "")
        Log("Update: " why)
    SetTimer UpdateStep, 0
    Upd.req := 0, Upd.step := ""
}
UpdateStep() {
    if !Upd.req
        return EndUpdate()
    try done := Upd.req.readyState = 4
    catch
        return EndUpdate()              ; no internet, try again later
    if !done {
        if (A_TickCount - Upd.since > 60000)
            EndUpdate()
        return
    }
    SetTimer UpdateStep, 0
    try {
        if (Upd.req.Status != 200)
            return EndUpdate()
        if (Upd.step = "list")
            ReadList(Upd.req.ResponseText)
        else
            KeepFile(Upd.req.ResponseBody)
    } catch Error as e
        EndUpdate(e.Message)
}
ReadList(text) {
    rows := StrSplit(Trim(text, " `r`n"), "`n", "`r"), v := RegExMatch(rows[1], "^version (\d+(?:\.\d+)+)$", &m) ? m[1] : ""
    if (v = "" || VerCompare(v, VERSION) <= 0 || v = Upd.bad)
        return EndUpdate()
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
    NextFile()
}
NextFile() {
    if (++Upd.at > Upd.list.Length)
        return TryNew()
    Upd.step := "file", Fetch(Upd.list[Upd.at].path "?" Upd.version)
}
KeepFile(body) {
    item := Upd.list[Upd.at], to := A_ScriptDir "\update\" item.file
    out := FileOpen(to, "w"), out.RawWrite(NumGet(ComObjValue(body), 8 + A_PtrSize, "ptr"), body.MaxIndex() + 1), out.Close()
    if (FileHash(to) != item.hash)
        return EndUpdate(item.path " didn't arrive right, trying again later")
    NextFile()
}
TryNew() {                              ; does the new version load without errors?
    if Running {                        ; the check holds everything up for a second, with the walking keys still down
        SetTimer TryNew, -5000
        return
    }
    code := 1
    try code := RunWait(ENGINE ' /ErrorStdOut /validate "' A_ScriptDir '\update\FunnyBeeMacro.ahk"', , "Hide")
    if (code != 0) {
        Upd.bad := Upd.version
        return EndUpdate("version " Upd.version " doesn't start here, so I keep this one")
    }
    EndUpdate(), Upd.ready := true
    Log("Update: version " Upd.version " is ready")
    SetTimer SwapIn, 1000
}
SwapIn() {
    if (Running || Ui.edit || Ui.anim)
        return
    SetTimer SwapIn, 0
    SetTimer SelfUpdate, 0
    try {
        for sub in ["lib\", ""]         ; the main file last
            loop files A_ScriptDir "\update\" sub "*.*"
                FileCopy A_LoopFileFullPath, A_ScriptDir "\" sub A_LoopFileName, true
        DirDelete A_ScriptDir "\update", true
    } catch Error as e {
        Upd.ready := false
        return Log("Update: couldn't swap the files, " e.Message)
    }
    IniWrite VERSION, INI, "App", "updated"
    Restart()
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
