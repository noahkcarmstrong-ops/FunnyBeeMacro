; Quests: reads the quest list on the left of the screen, picks what to do next, and knows when
; the quest is finished. Finished tasks disappear from the list in the game.
global Quest := {on: false, title: "", tasks: [], field: "", mob: "", until: 0, line: "", eta: -1, done: false}
global MobSeen := Map()                 ; when we last went after the mobs of each field
global MOBS := Map(                     ; where they live, minutes until they're back
    "Ladybug", {fields: ["Strawberry", "Mushroom", "Clover"], wait: 5.5},
    "Rhino", {fields: ["Clover", "Blue Flower", "Bamboo", "Pineapple"], wait: 5.5},
    "Spider", {fields: ["Spider"], wait: 30.5},
    "Mantis", {fields: ["Pineapple", "Pine Tree"], wait: 20.5},
    "Scorpion", {fields: ["Rose"], wait: 20.5},
    "Werewol", {fields: ["Cactus", "Pumpkin", "Pine Tree"], wait: 60})

; ---------------------------------------------------------------- reading
; Returns the text lines of the quest list as {text, x, y} in window pixels.
QuestText(bmp, mode := "") {
    if (mode = "")
        mode := Integer(IniRead(INI, "Quests", "read", 100))
    x0 := 13, y0 := offsetY + 156, w := 243, h2 := Min(700, windowHeight - 130 - y0)
    big := Gdip_CreateBitmap(w * 3, h2 * 3), gfx := Gdip_GraphicsFromImage(big)
    Gdip_SetInterpolationMode(gfx, 7)
    Gdip_DrawImage(gfx, bmp, 0, 0, w * 3, h2 * 3, x0, y0, w, h2)
    Gdip_DeleteGraphics(gfx)
    lines := []
    try {
        for line in OcrLines(big, mode)
            lines.Push({text: line.text, x: x0 + line.x / 3, y: y0 + (line.y + line.h / 2) / 3})
    } catch Error as e
        Log("Couldn't read text: " e.Message)
    Gdip_DisposeImage(big)
    return lines
}
OcrLines(bmp, mode) {
    static lang := ""
    opt := mode ? {monochrome: mode} : {grayscale: true}
    if (lang = "") {
        try OCR.LoadLanguage("en-US"), lang := "en-US"
        catch
            lang := "FirstFromAvailableLanguages"
    }
    opt.lang := lang, out := []
    for line in OCR.FromBitmap(bmp, opt).Lines
        out.Push({text: line.Text, x: line.x, y: line.y, h: line.h})
    return out
}
ReadQuests(mode := "", bmp := 0) {
    own := !bmp
    if own {
        UpdateWindow()
        bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    }
    list := ParseQuests(QuestText(bmp, mode))
    for q in list
        q.bars := HasBar(bmp, q.y)
    if own
        Gdip_DisposeImage(bmp)
    return list
}
; An unfinished task has red showing at the right end of its bar.
HasBar(bmp, y) {
    red := 0
    loop 5 {
        v := Rgb(Gdip_GetPixel(bmp, 252, Round(y) + 18 + A_Index) & 0xFFFFFF)
        red += v[1] - v[2] > 28 && v[1] - v[3] > 18
    }
    return red >= 3
}
ParseQuests(lines) {
    static verbs := ["Collect", "Defeat", "Catch", "Use", "Get", "Feed", "Craft", "Find", "Convert", "Make", "Gather", "Plant", "Harvest", "Complete", "Raise", "Earn", "Donate", "Hatch", "Pop", "Talk"]
    loop lines.Length - 1 {             ; top to bottom, and left to right when a line got split in two
        i := A_Index + 1
        while (i > 1 && (lines[i].y < lines[i - 1].y - 5 || (Abs(lines[i].y - lines[i - 1].y) <= 5 && lines[i].x < lines[i - 1].x)))
            t := lines[i], lines[i] := lines[i - 1], lines[i - 1] := t, i--
    }
    rows := []
    for l in lines {
        if (rows.Length && Abs(rows[rows.Length].y - l.y) <= 5)
            rows[rows.Length].text .= " " l.text
        else
            rows.Push({text: l.text, x: l.x, y: l.y})
    }
    quests := [], task := 0, lastY := -99
    for l in rows {
        text := Trim(RegExReplace(l.text, "\s+[xX×*:]\s*$"))
        text := RegExReplace(text, "^([^A-Za-z0-9(]+|[A-Za-z@&]{1,2}[^A-Za-z\s]*)\s+(?=[A-Z])")    ; the bear's face
        if (StrLen(RegExReplace(text, "[^A-Za-z0-9]")) < 2)
            continue
        first := RegExReplace(StrSplit(text, " ")[1], "[^A-Za-z]"), isTask := false
        for v in verbs
            if (first = v || (StrLen(v) > 4 && RegExMatch(text, "\d") && Near(first, v) <= 1))
                isTask := true
        isTask := isTask || RegExMatch(text, "i)\b(pollen|nectar) (from|of)\b|\bpollen\.")
        if (quests.Length && Near(text, "Complete! Talk to") <= 4) {
            quests[quests.Length].complete := true, task := 0, lastY := l.y
            continue
        }
        if (task && l.y - lastY < 17 && !RegExMatch(task.text, "\d\s*/\s*\d|\d\s*%"))       ; second line of the same bar
            task.text .= " " text
        else if (quests.Length && (isTask || RegExMatch(text, "\d\s*/\s*\d|\d\s*%"))) {
            task := {text: text}
            quests[quests.Length].tasks.Push(task)
        } else if (StrLen(RegExReplace(text, "[^A-Za-z]")) >= 4)
            quests.Push({title: text, y: l.y, tasks: [], complete: false}), task := 0
        lastY := l.y
    }
    for q in quests
        for t in q.tasks
            ReadTask(t)
    return quests
}
; Works out what a task wants, how far along it is, and where to do it.
ReadTask(t) {
    text := t.text, t.have := 0, t.need := 0, t.kind := "", t.fields := [], t.pct := 0
    while (new := RegExReplace(text, "(?<=[\d.,])[oO](?=[\doO.,/]|\b)|(?<=[/\s])[oO](?=\d)", "0")) != text
        text := new
    text := RegExReplace(text, "\bIO\b", "10")
    while (new := RegExReplace(text, "(\d) (\d{3})(?=\D|$)", "$1.$2")) != text   ; "15 000 000"
        text := new
    if RegExMatch(text, "\s([\d.,]*\d)\s", &m)
        t.need := Digits(m[1])
    if RegExMatch(text, "([\d.,]*\d)\s*/\s*([\d.,]*\d)\D*$", &m) {
        t.have := Digits(m[1]), t.need := t.need && Digits(m[2]) != t.need ? t.need : Digits(m[2])
    } else if (t.need && RegExMatch(text, "([\d.,:;'|\s]+)\D{0,2}$", &m)) {    ; the slash was misread
        tail := RegExReplace(m[1], "\D"), n := StrLen(t.need)
        if (StrLen(tail) > n && SubStr(tail, -n) = t.need) {
            tail := SubStr(tail, 1, -n)
            t.have := Integer(tail)
            if (t.have > t.need)
                t.have := Integer("0" SubStr(tail, 1, -1))
        }
    }
    if RegExMatch(text, "(\d+)\s*%", &m)
        t.pct := Integer(m[1])
    else if (t.need > 0)
        t.pct := Min(100, t.have * 100 / t.need)
    if (Near(text, "Defeat") <= 1) {
        for mob, info in MOBS
            if (Near(text, mob) <= (StrLen(mob) > 5 ? 2 : 1))
                t.kind := "mob", t.mob := mob, t.fields := info.fields
        return
    }
    strong := PLACES[S["Field"]].bees >= 15
    if (Near(text, "Nectar") <= 1)
        return
    if (Near(text, "Pollen") <= 1) {
        t.kind := "pollen"
        best := 2
        for f in FIELDS {
            off := Near(text, (f = "Spider" || f = "Rose") ? f " Field" : f) - StrLen(f) / 100
            if (off < best)
                best := off, t.fields := [f]
        }
        if !t.fields.Length {
            if RegExMatch(text, "i)\bred\b")
                t.fields := [strong ? "Rose" : "Mushroom"]
            else if RegExMatch(text, "i)\bblue\b")
                t.fields := [strong ? "Pine Tree" : "Blue Flower"]
            else if RegExMatch(text, "i)\bwhite\b")
                t.fields := [strong ? "Pumpkin" : "Sunflower"]
            else if RegExMatch(text, "i)from|field|patch|forest")
                t.kind := ""            ; it names a place we couldn't read, so don't guess
            else
                t.fields := [S["Field"]]
        }
    } else if RegExMatch(text, "i)token|honey\b")
        t.kind := "pollen", t.fields := [S["Field"]]
}
Digits(s) => Integer("0" RegExReplace(s, "\D"))
; How many letters are off between a word and the closest spot in a text. Forgives misread letters.
Near(text, word) {
    text := StrLower(text), word := StrLower(word)
    row := [0]
    loop StrLen(word)
        row.Push(A_Index)
    best := row[row.Length]
    loop parse text {
        c1 := A_LoopField, diag := row[1]
        loop StrLen(word) {
            old := row[A_Index + 1]
            row[A_Index + 1] := Min(diag + (SubStr(word, A_Index, 1) != c1), old + 1, row[A_Index] + 1)
            diag := old
        }
        best := Min(best, row[row.Length])
    }
    return best
}

; ---------------------------------------------------------------- choosing
CanDo(q) {
    if !q.tasks.Length
        return false
    for t in q.tasks
        if (t.kind = "")
            return false
    return true
}
Minutes(q) {                            ; rough guess, only used to compare quests
    most := 0, sum := 0
    for t in q.tasks {
        if (t.kind = "mob")
            most := Max(most, Ceil((t.need - t.have) / t.fields.Length) * MOBS[t.mob].wait)
        else
            sum += (t.need - t.have) / 200000
    }
    return Max(most, sum)
}
FindQuest(list, title) {
    best := 0, bestOff := Max(2, StrLen(title) * 0.3)
    for q in list {
        off := Near(q.title, title)
        if (off < bestOff)
            best := q, bestOff := off
    }
    return best
}
; Called at the start of a run. Returns a message if it can't start.
SetupQuest(skipIt := false) {
    global Quest
    Quest := {on: false, title: "", tasks: [], field: "", mob: "", until: 0, line: "", eta: -1, done: false
        , gone: 0, missing: 0, last: 0, changed: 0, newKeys: "", startKey: "", startHave: 0, startTime: 0}
    if (S["Quest"] = "Off" || skipIt)
        return ""
    Sleep 400
    list := ReadQuests()
    if !HasTasks(list) {                ; the list is closed or another page is open, so press the ? button
        UpdateWindow()
        MouseMove 84, offsetY + 120, 0
        Sleep 60
        Click
        Sleep 250
        MouseMove 350, offsetY + 100, 0
        Sleep 900
        list := ReadQuests()
    }
    LogQuests(list)
    if !HasTasks(list) {
        Snapshot("no-quests")
        return "I can't read your quest list. Open it (the ? button at the top left) and press Start again."
    }
    pick := 0
    if (S["Quest"] = "Fastest one") {
        for q in list
            if (CanDo(q) && (!pick || Minutes(q) < Minutes(pick)))
                pick := q
        if !pick
            return "None of your quests are ones I can finish by myself yet."
    } else if !(pick := FindQuest(list, S["Quest"]))
        return "I can't see the quest `"" S["Quest"] "`" in your list. Pick it again in the menu."
    if !pick.tasks.Length
        return pick.title " looks finished already. Go claim it!"
    Quest.on := true, Quest.title := pick.title, Quest.tasks := pick.tasks
    Log("Quest: " pick.title)
    return PickJob() ? "" : "I can't do what's left of " pick.title " yet: " pick.tasks[1].text
}
HasTasks(list) {
    for q in list
        if q.tasks.Length
            return true
    return false
}
LogQuests(list) {
    for q in list {
        Log("Quest list: " q.title)
        for t in q.tasks
            Log("    " (t.kind = "" ? "(not yet) " : "") t.text " -> " Round(t.pct) "% " (t.fields.Length ? t.fields[1] : ""))
    }
}
; Mobs that are back come first, then pollen, then waiting where the next mob shows up.
PickJob() {
    now := A_TickCount, soon := 0, pollen := ""
    for t in Quest.tasks {
        if (t.kind = "pollen" && pollen = "")
            pollen := t.fields[1]
        if (t.kind != "mob")
            continue
        for f in t.fields {
            ready := MobSeen.Has(t.mob f) ? MobSeen[t.mob f] + MOBS[t.mob].wait * 60000 : 0
            if (AvoidUntil.Has(f) && AvoidUntil[f] > ready)
                ready := AvoidUntil[f]
            if (!soon || ready < soon.ready)
                soon := {ready: ready, field: f, mob: t.mob}
        }
    }
    if (soon && (soon.ready <= now || pollen = ""))
        Quest.field := soon.field, Quest.mob := soon.mob, Quest.ready := soon.ready
    else if (pollen != "")
        Quest.field := pollen, Quest.mob := ""
    else
        return false
    Quest.until := 0                    ; the clock for a mob starts when we get there
    return true
}
; Back at the hive with nothing left in the quest: look again from here, so one bad background
; can't end it early.
ConfirmDone() {
    Quest.gone := 0
    loop 4 {
        QuestTick(true)
        if !Quest.gone
            return false
        Wait(400)
    }
    Snapshot("quest-done")
    Quest.done := true, Quest.line := "Quest done!"
    return true
}
; Looks at the quest list now and then while farming. Returns true when it's time to leave the field.
QuestTick(force := false) {
    if !Quest.on
        return false
    if (Quest.mob != "") {
        if !Quest.until
            Quest.until := Max(A_TickCount, Quest.ready) + 60000
        else if (Foes.Length && A_TickCount - Quest.until < 180000)
            Quest.until := Max(Quest.until, A_TickCount + 4000)     ; it's still alive, let the bees finish it
        else if (A_TickCount > Quest.until && Stat.field = Quest.field) {
            MobSeen[Quest.mob Quest.field] := A_TickCount, old := Quest.field
            PickJob()
            if (Quest.field != old)
                return true
        }
    }
    if (!force && A_TickCount - Quest.last < (Quest.gone || Quest.missing ? 1500 : 15000))
        return false
    if (Dirs != "")
        Steer("")                       ; stand still, reading takes a moment
    Quest.last := A_TickCount
    list := ReadQuests(), q := FindQuest(list, Quest.title)
    if !q {
        if (list.Length && ++Quest.missing >= 8)
            throw StopRun("I can't see the quest in your list any more")
        return false
    }
    Quest.missing := 0
    if !q.tasks.Length {
        Quest.gone := q.complete ? 4 : q.bars ? 0 : Quest.gone + 1
        return Quest.gone >= 4          ; four looks in a row. FarmTrip checks again back home
    }
    Quest.gone := 0
    now := TaskKeys(q.tasks)
    if (now != TaskKeys(Quest.tasks)) { ; a task finished, or we misread one. Wait until it reads the same 4 times
        Quest.changed := now = Quest.newKeys ? Quest.changed + 1 : 1, Quest.newKeys := now
        if (Quest.changed < 4) {
            Quest.last -= 13500
            return false
        }
    }
    Quest.changed := 0, Quest.tasks := q.tasks
    ShowQuest()
    if (now = Quest.newKeys) {
        Quest.newKeys := "", old := Quest.field
        Log("Quest tasks left: " now)
        if !PickJob()
            throw StopRun("The rest of the quest needs you: " q.tasks[1].text)
        return Quest.field != old
    }
    return false
}
TaskKeys(tasks) {
    out := ""
    for t in tasks
        out .= t.kind (t.kind = "mob" ? t.mob : t.fields.Length ? t.fields[1] : "?") t.need " "
    return out
}
ShowQuest() {
    sum := 0
    for t in Quest.tasks
        sum += t.pct
    Quest.line := Quest.title "  " Round(sum / Quest.tasks.Length) "%"
    t := Quest.tasks[1], key := t.kind t.need
    if (Quest.startKey != key || t.have < Quest.startHave)
        Quest.startKey := key, Quest.startHave := t.have, Quest.startTime := A_TickCount, Quest.eta := -1
    else if (Quest.tasks.Length = 1 && t.have > Quest.startHave && A_TickCount - Quest.startTime > 60000)
        Quest.eta := (t.need - t.have) / (t.have - Quest.startHave) * (A_TickCount - Quest.startTime) / 60000
}
; The first time a new version runs, read one of its own saved pictures and write down how it went.
CheckReader() {
    pic := A_ScriptDir "\logs\died.jpg"
    if (Running || !S["Debug"] || IniRead(INI, "Quests", "checked", "") = VERSION || !FileExist(pic))
        return
    IniWrite VERSION, INI, "Quests", "checked"
    global windowWidth, windowHeight, offsetY
    FindOffset()
    bmp := Gdip_CreateBitmapFromFile(pic)
    windowWidth := Gdip_GetImageWidth(bmp), windowHeight := Gdip_GetImageHeight(bmp)
    best := -1
    for mode in [100, 120, 85, 0] {
        t0 := A_TickCount, list := ReadQuests(mode, bmp), good := 0
        for q in list
            for t in q.tasks
                good += t.need > 0 && RegExMatch(t.text, "\d\s*/\s*\d|\d\s*%") ? 1 : 0
        Log("Reader check " mode ": " list.Length " quests, " good " tasks, " (A_TickCount - t0) " ms")
        LogQuests(list)
        if (good > best)
            best := good, IniWrite(mode, INI, "Quests", "read")
    }
    Gdip_DisposeImage(bmp)
    for name in ["missed-Spider-fly", "left-field", "no-make-honey", "ramp", "facing-hive"]
        if (bmp := Gdip_CreateBitmapFromFile(A_ScriptDir "\logs\" name ".jpg")) {
            t0 := A_TickCount, n := ReadHoney(bmp)
            Log("Honey check " name ": " Commas(n) ", " (A_TickCount - t0) " ms")
            Gdip_DisposeImage(bmp)
        }
}

; Is that prompt at the top the hive's "Make Honey"? Tries the picture first, then reads the words.
; While honey is being made, the prompt is red and says "Stop Making Honey".
MakingHoney() {
    UpdateWindow()
    bmp := Grab(windowX + windowWidth // 2 - 100 "|" windowY + offsetY + 50 "|260|60"), red := 0
    loop 100 {
        v := Rgb(Gdip_GetPixel(bmp, Mod(A_Index * 37, 260), Mod(A_Index * 23, 60)) & 0xFFFFFF)
        red += v[1] > 150 && v[1] - v[2] > 95 && v[1] - v[3] > 95 && v[2] < 100
    }
    Gdip_DisposeImage(bmp)
    return red > 35
}
AtHive() {
    if (SeesPrompt("makehoney") || MakingHoney())
        return true
    if (PromptBlue() < 20)
        return false
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 40 "|420|75")
    text := ""
    try for line in OcrLines(bmp, 0)
        text .= line.text " "
    Gdip_DisposeImage(bmp)
    return Near(text, "Make Honey") <= 3
}
