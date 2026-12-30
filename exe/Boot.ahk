; The part that sits inside FunnyBeeMacro.exe. It unpacks the macro the first time, puts a shortcut on the desktop
; and starts it. The macro itself stays in normal files next to it, so updates only have to replace those.
#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
try Boot()
catch as e
    MsgBox "Funny Bee Macro couldn't start:`n`n" e.Message, "Funny Bee Macro", "Icon!"
ExitApp

Boot() {
    ; next to a macro you already have, or in its own folder
    home := FileExist(A_ScriptDir "\FunnyBeeMacro.ahk") ? A_ScriptDir : EnvGet("LOCALAPPDATA") "\FunnyBeeMacro"
    main := home "\FunnyBeeMacro.ahk", exe := home "\FunnyBeeMacro.exe"
    DirCreate home "\lib"
    pack := OpenPack()
    if (VerCompare(Installed(main), pack.version) < 0 || !Complete(home, pack))
        Unpack(home, pack)
    if (A_ScriptFullPath != exe && (!FileExist(exe) || FileGetSize(exe) != FileGetSize(A_ScriptFullPath))) {
        try FileCopy A_ScriptFullPath, exe, true
        catch                           ; the old one is open right now, that one works too
            if !FileExist(exe)
                throw
    }
    link := A_Desktop "\Funny Bee Macro.lnk", old := ""
    if FileExist(link)
        try FileGetShortcut link, &old
    if (old != exe)
        try FileCreateShortcut exe, link, home, , "Bee Swarm Simulator macro", exe
    if (A_Args.Length && A_Args[1] = "/setup")
        return
    Run '"' exe '" /script "' main '"', home
}
Installed(main) {
    if !FileExist(main)
        return "0"
    return RegExMatch(FileRead(main, "UTF-8"), 'm)^global VERSION := "([\d.]+)"', &m) ? m[1] : "0"
}
Complete(home, pack) {
    for f in pack.files
        if !FileExist(home "\" f.name)
            return false
    return true
}
; The pack is one block: "version 1.2", then "size name" for every file, an empty line, and then all the files in a row.
OpenPack() {
    res := DllCall("FindResource", "ptr", 0, "str", "PACK", "ptr", 10, "ptr")
    if !res
        throw Error("This file is damaged. Please download it again.")
    size := DllCall("SizeofResource", "ptr", 0, "ptr", res, "uint")
    data := DllCall("LockResource", "ptr", DllCall("LoadResource", "ptr", 0, "ptr", res, "ptr"), "ptr")
    head := NumGet(data, "uint"), pack := {version: "0", files: []}, at := 4 + head
    loop parse RTrim(StrGet(data + 4, head, "UTF-8"), "`n"), "`n" {
        p := InStr(A_LoopField, " "), a := SubStr(A_LoopField, 1, p - 1), b := SubStr(A_LoopField, p + 1)
        if (A_Index = 1)
            pack.version := b
        else
            pack.files.Push({name: StrReplace(b, "/", "\"), size: Integer(a), data: data + at}), at += Integer(a)
    }
    if (at != size)
        throw Error("This file is damaged. Please download it again.")
    return pack
}
Unpack(home, pack) {
    for f in pack.files {
        out := FileOpen(home "\" f.name, "w-wd", "CP0")
        if !out
            throw Error("I can't write to " home)
        out.RawWrite(f.data, f.size), out.Close()
    }
}
