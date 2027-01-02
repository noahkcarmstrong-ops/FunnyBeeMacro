; Quests: reads the quest list on the left of the screen, picks what to do next, and knows when
; the quest is finished. Finished tasks disappear from the list in the game.
global Quest := {check: false, on: false, all: false, saw: false, skipped: "", title: "", tasks: [], field: "", mob: "", until: 0, line: "", eta: -1, done: false}
global MobSeen := Map()                 ; when we last went after the mobs of each field
; New parts that nobody tried in the real game yet: ants, claiming quests, visiting free places. Off unless you turn it on.
Extras() => S["Extras"] = "On"
global ALL_QUESTS := "All of them"
; How much pollen of a color one swing gives: the share of flowers in that color times their size (a double
; flower gives 2x, a triple 3x). Shares and sizes are from the wiki's field pages; Rose's and Cactus' sizes are close guesses.
global YIELD := Map("White", Map("Coconut", 2.63, "Spider", 2.0, "Pineapple", 1.89, "Pumpkin", 1.62, "Dandelion", 0.98, "Sunflower", 0.76)
    , "Red", Map("Pepper", 2.55, "Rose", 2.08, "Mountain Top", 1.5, "Strawberry", 1.4, "Cactus", 1.2, "Mushroom", 0.78)
    , "Blue", Map("Stump", 2.27, "Pine Tree", 2.08, "Mountain Top", 1.5, "Bamboo", 1.39, "Cactus", 1.2, "Blue Flower", 0.77))
; Where Blooms drop each petal color, the best field first
global PETALS := Map("White", ["Spider", "Dandelion", "Coconut"], "Pink", ["Strawberry", "Mountain Top"], "Red", ["Strawberry", "Mushroom", "Rose"]
    , "Blue", ["Blue Flower", "Bamboo", "Pine Tree", "Stump"], "Cyan", ["Stump", "Bamboo", "Blue Flower"], "Black", ["Cactus"], "Violet", ["Clover"]
    , "Green", ["Clover"], "Scarlet", ["Pepper", "Rose"], "Yellow", ["Sunflower"], "Gray", ["Pumpkin", "Spider"], "Merigold", ["Stump"], "Marigold", ["Stump"])
global MOBS := Map(                     ; where they live, minutes until they're back
    "Ladybug", {fields: ["Strawberry", "Mushroom", "Clover"], wait: 5.5},
    "Rhino", {fields: ["Clover", "Blue Flower", "Bamboo", "Pineapple"], wait: 5.5},
    "Spider", {fields: ["Spider"], wait: 30.5},
    "Mantis", {fields: ["Pineapple", "Pine Tree"], wait: 20.5},
    "Scorpion", {fields: ["Rose"], wait: 20.5},
    "Werewol", {fields: ["Cactus", "Pumpkin", "Pine Tree"], wait: 60},
    "Mondo", {fields: ["Mountain Top"], wait: 50},        ; he comes every hour, see MobDue
    "Any mob", {fields: ["Clover", "Strawberry", "Mushroom", "Blue Flower", "Bamboo", "Pineapple"], wait: 5.5})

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
ReadWords(mode := "", bmp := 0) {       ; the old way, straight from the text. ReadQuests is in QuestRead.ahk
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
    static verbs := ["Collect", "Defeat", "Catch", "Use", "Get", "Feed", "Craft", "Find", "Convert", "Make", "Gather", "Plant", "Harvest", "Complete", "Raise", "Earn", "Donate", "Hatch", "Pop", "Talk", "Admire", "Gander"]
    ; these can start a quest's name too, so they need a number behind them
    static more := ["Reach", "Obtain", "Discover", "Chase", "Match", "Spawn", "Summon", "Open", "Deliver", "Share", "Equip", "Purchase", "Buy", "Activate", "Check", "Put", "Give", "Ask", "Capture", "Play", "Stick", "Dig"]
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
        for v in more
            isTask := isTask || (first = v && RegExMatch(text, "\d"))
        isTask := isTask || RegExMatch(text, "i)\b(pollen|nectar) (from|of)\b|\bpollen\.")
        if (quests.Length && Near(text, "Complete! Talk to") <= 4) {
            quests[quests.Length].complete := true, quests[quests.Length].talk := text, task := 0, lastY := l.y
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
    text := CleanWords(t.text), t.have := 0, t.need := 0, t.kind := "", t.fields := [], t.pct := 0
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
    if SortTask(t, text)                ; lib\Places.ahk: everything that isn't pollen, petals or a normal mob
        return
    if (Near(text, "Defeat") <= 1 || AntName(text) != "" && !RegExMatch(text, "i)collect|pollen|field|token|goo\b")) {      ; only "Defeat" ever goes with ants
        if ((ant := AntName(text)) != "")
            return (t.kind := "ant", t.mob := ant)
        for mob, info in MOBS
            if (!RegExMatch(text, "i)\bants?\b") && Near(text, mob) <= (StrLen(mob) > 5 ? 2 : 1))
                t.kind := "mob", t.mob := mob, t.fields := info.fields
        return
    }
    if (Near(text, "Nectar") <= 1)
        return
    if RegExMatch(text, "i)petal|bloom") {
        for color, where in PETALS
            if (Near(text, color " ") <= (StrLen(color) > 5 ? 1 : 0))
                t.kind := "pollen", t.fields := where
        if (t.kind = "")                ; "Catch 50 Bloom Petals": any color, so any field
            t.kind := "pollen"
        t.petals := true
        return
    }
    if (Near(text, "Pollen") <= 1 || t.need >= 1000 && RegExMatch(text, "i)^\W*collect [\d.,]+ (red|blue|white)\b") && !RegExMatch(text, "i)token|petal|goo")
        || t.need >= 1000 && RegExMatch(text, "i)^\W*collect .*\bfrom (the )?\w") && !RegExMatch(text, "i)token|petal|goo|nectar|planter|lobs?\b")) {     ; "2.700.000 n from the Spider Field": nothing else comes in thousands from a field
        t.kind := "pollen"
        best := 2
        for f in FIELDS {
            off := Near(text, (f = "Spider" || f = "Rose") ? f " Field" : f) - StrLen(f) / 100
            if (off < best && off <= (StrLen(f) > 6 ? 2 : 1))       ; "over" out of Sunflower isn't Clover
                best := off, t.fields := [f]
        }
        if (!t.fields.Length && (f := ClosestField(text)) != "")
            t.fields := [f]
        if !t.fields.Length {
            if RegExMatch(text, "i)\bred\b")
                t.color := "Red"
            else if RegExMatch(text, "i)\bblue\b")
                t.color := "Blue"
            else if RegExMatch(text, "i)\bwhite\b")
                t.color := "White"
            else if RegExMatch(text, "i)from|field|patch|forest")
                t.kind := ""            ; it names a place we couldn't read, so don't guess
            ; no field and no color: anywhere is fine
        }
    } else if RegExMatch(text, "i)token|honey\b") && !RegExMatch(text, "i)^\W*(use|feed|craft|buy|donate|talk|discover)")
        t.kind := "pollen"              ; honey and ability tokens drop in every field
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

; "Pollen from BQoo": whatever it says there, it can only be one of the zones. The one that looks most like it, if that's clear
ClosestField(text) {
    if !RegExMatch(text, "i)from (?:the )?([a-z][a-z '.]{2,24}?)(?: (?:field|patch|forest)\b.*|[\s.,]*[\d|/\\].*|\W*)$", &m)
        return ""
    word := RegExReplace(StrLower(m[1]), "[^a-z]"), best := "", off := 9, next := 9
    for f in FIELDS {
        name := RegExReplace(StrLower(f), "[^a-z]"), n := Letters(word, name) / Max(StrLen(word), StrLen(name))
        if (n < off)
            next := off, off := n, best := f
        else
            next := Min(next, n)
    }
    return off <= 0.5 && next - off >= 0.2 ? best : ""
}
; ---------------------------------------------------------------- choosing
CanDo(q) {
    if !q.tasks.Length
        return false
    for t in q.tasks
        if (t.kind = "" || (t.kind = "ant" && !AntsOk()))
            return false
    return true
}
Minutes(q) {                            ; rough guess, only used to compare quests
    most := 0, sum := 0
    for t in q.tasks {
        if (t.kind = "mob")
            most := Max(most, Ceil((t.need - t.have) / t.fields.Length) * MOBS[t.mob].wait)
        else if (t.kind = "ant")
            most := Max(most, AntMinutes(t))
        else if t.HasProp("petals")
            sum += (t.need - t.have) * 2
        else if (t.kind = "place")
            most := Max(most, SpotMinutes(t))
        else
            sum += (t.need - t.have) / 200000
    }
    return Max(most, sum)
}
FindQuest(list, title) {
    best := 0, bestOff := Max(2, StrLen(title) * 0.3)
    for q in list {
        if OtherNumber(q.title, title)
            continue
        off := Near(q.title, title)
        if (off < bestOff)
            best := q, bestOff := off
    }
    return best
}
; Called at the start of a run. Returns a message if it can't start.
SetupQuest(skipIt := false) {
    global Quest
    Quest := {on: false, all: false, saw: false, skipped: "", title: "", tasks: [], field: "", mob: "", until: 0, line: "", eta: -1, done: false
        , gone: 0, missing: 0, last: 0, changed: 0, all: false, saw: false, skipped: "", newKeys: "", startKey: "", startHave: 0, startTime: 0, active: "", tried: 0, ready: 0, order: Picked(), check: false}
    if (S["Quest"] = "Off" || skipIt)
        return ""
    Sleep 400
    list := WholeList()                 ; all of them, from the quest menu
    if !HasTasks(list) {
        Snapshot("no-quests")
        return "I can't read your quest menu (the ? button at the top left). Try once more."
    }
    pick := 0
    if (S["Quest"] = ALL_QUESTS) {
        Quest.all := true, pick := QuestNow(list)
        if (!pick.tasks.Length && !CanClaim(list) && NeedsQuest() = "")
            return pick.complete ? "All your quests are done! Go claim them." : "I can't do any of these quests by myself yet."
    } else if (Quest.order.Length > 1) {     ; several, in the order you clicked them
        Quest.all := true, mine := InOrder(list)
        if !mine.Length
            return "I can't see the quests you selected in your list. Press Refresh and select them again."
        pick := QuestNow(list)
        if (!pick.tasks.Length && !CanClaim(mine))
            return pick.complete ? "The quests you selected are done! Go claim them." : "What's left of the quests you selected needs you."
    } else if (S["Quest"] = "Fastest one") {
        for q in list
            if (CanDo(q) && (!pick || Minutes(q) < Minutes(pick)))
                pick := q
        if (!pick && !(pick := CanClaim(list)))
            return "None of your quests are ones I can finish by myself yet."
    } else if !(pick := FindQuest(list, S["Quest"]))
        return "I can't see the quest `"" S["Quest"] "`" in your list. Pick it again in the menu."
    if (!pick.tasks.Length && !CanClaim(Quest.all ? list : [pick]) && !(Quest.all && NeedsQuest() != ""))
        return pick.title " looks finished already. Go claim it!"
    Quest.on := true, Quest.title := pick.title, Quest.tasks := pick.tasks
    Log("Quest: " pick.title (Quest.skipped != "" ? " (not these yet: " Quest.skipped ")" : ""))
    return PickJob() || !pick.tasks.Length ? "" : "I can't do what's left of " pick.title " yet: " pick.tasks[1].text WhyNot(pick.tasks[1])
}
HasTasks(list) {
    for q in list
        if (q.tasks.Length || q.complete)
            return true
    return false
}
LogQuests(list) {
    for q in list {
        Log("Quest list: " q.title)
        for t in q.tasks
            Log("    " (t.kind = "" ? "(not yet) " : "") t.text " -> " Round(t.pct) "% " (t.kind = "" ? WhyNot(t) : TaskPlace(t)))
    }
}
; When the first of this task's mobs is back, in A_TickCount
MobReady(t) {
    soon := 0
    for f in t.fields {
        if (PLACES[f].bees > MaxBees())
            continue
        ready := Max(MobSeen.Has(t.mob f) ? MobSeen[t.mob f] : 0, MobDue(t.mob), AvoidUntil.Has(f) ? AvoidUntil[f] : 0)
        if (!soon || ready < soon)
            soon := Max(1, ready)
    }
    return soon ? soon : A_TickCount + 3600000
}
; ---- what it's doing, what comes next and what it keeps an eye on, for the box on the screen
MobName(mob) => mob = "Werewol" ? "Werewolf" : mob = "Rhino" ? "Rhino Beetle" : mob = "Any mob" ? "a mob" : mob
TimerText(ms) => (s1 := Max(0, Ceil(ms / 1000)), Format("{}:{:02}", s1 // 60, Mod(s1, 60)))
TaskNow() {                             ; the task this field is for
    best := 0
    for t in Quest.tasks {
        if (Quest.mob != "" ? t.kind = "mob" && t.mob = Quest.mob : t.kind = "pollen") {
            here := !t.fields.Length
            for f in t.fields
                here := here || f = Quest.field
            if (here && (!best || t.fields.Length && !best.fields.Length))
                best := t
        }
    }
    return best
}
BoxText(t) {                            ; short enough for the box: "220K Pollen, Cactus"
    text := RegExReplace(RegExReplace(TaskText(t), "^Collect ", ""), " (from|in) the (.+) Field", ", $2")
    while RegExMatch(text, "\d{1,3}(,\d{3})+", &m)
        text := StrReplace(text, m[0], ShortHoney(StrReplace(m[0], ",")), , , 1)
    return text
}
PlanNow() {
    if !Quest.on
        return ""
    if (Quest.mob != "") {
        name := MobName(Quest.mob), wait := Quest.ready - A_TickCount
        return Stat.field != Quest.field ? "Now: going to kill " name : wait > 0 ? "Now: waiting for " name ", " TimerText(wait) : Foes.Length ? "Now: fighting " name : "Now: looking for " name
    }
    return (t := TaskNow()) ? "Now: " BoxText(t) " (" Floor(t.pct) "%)" : "Now: farming " Quest.field
}
PlanNext() {
    now := TaskNow()
    for t in Quest.tasks
        if (t != now && (t.kind != "mob" || MobReady(t) <= A_TickCount))
            return "Next: " BoxText(t)
    mine := Quest.HasProp("active") && Quest.active != "" ? Quest.active : Quest.title
    if Quest.all
        for q in ChosenOnly() ? InOrder(QTab.list) : QTab.list
            if (q.title != mine && !q.complete && q.tasks.Length && q.no < q.tasks.Length)
                return "Next: " q.title
    return "Next: hand it in"
}
PlanLook() {
    best := 0, at := 0
    for t in Quest.tasks
        if (t.kind = "mob" && t.mob != Quest.mob && (!best || MobReady(t) < at))
            best := t, at := MobReady(t)
    return best ? "Looking out for: " MobName(best.mob) (at > A_TickCount ? ", back in " TimerText(at - A_TickCount) : ", it's back") : ""
}
; Mobs that are back come first, then pollen, then waiting where the next mob shows up.
PickJob() {
    SortFields()
    now := A_TickCount, soon := 0, work := false, ants := AntsLeft() && AntsOk()
    for t in Quest.tasks {
        if (t.kind = "pollen" || t.kind = "place")      ; farm until the place is ready again
            work := true
        if (t.kind != "mob")
            continue
        for f in t.fields {
            if (PLACES[f].bees > MaxBees())
                continue
            ready := Max(MobSeen.Has(t.mob f) ? MobSeen[t.mob f] : 0, MobDue(t.mob))
            if (AvoidUntil.Has(f) && AvoidUntil[f] > ready)
                ready := AvoidUntil[f]
            if (!soon || ready < soon.ready)
                soon := {ready: ready, field: f, mob: t.mob}
        }
    }
    if (soon && (soon.ready <= now || !work))
        Quest.field := soon.field, Quest.mob := soon.mob, Quest.ready := soon.ready
    else if (work || ants)              ; FarmTrip does the ants when there's a free pass, and farms until then
        Quest.field := BestQuestField(), Quest.mob := ""
    else
        return false
    Quest.until := 0, Quest.saw := false        ; the clock for a mob starts when we get there
    return true
}
; One trip should help as many tasks as it can.
BestQuestField() {
    SortFields()
    best := S["Field"], most := 0
    for f in FIELDS {
        if (PLACES[f].bees > MaxBees() || AvoidUntil.Has(f) && A_TickCount < AvoidUntil[f])
            continue
        score := f = Quest.field ? 0.15 : f = S["Field"] ? 0.1 : 0       ; don't change fields for nothing
        for t in Quest.tasks {
            if (t.kind != "pollen")
                continue
            if !t.fields.Length
                score += 0.3 + (f = S["Field"] ? 0.15 : 0)
            for i, name in t.fields
                if (name = f)
                    score += t.HasProp("color") ? YIELD[t.color][f] / YIELD[t.color][t.fields[1]] : i = 1 ? 1 : 0.7
        }
        if (score > most)
            best := f, most := score
    }
    return best
}
; The most bees we can be sure you have: enough for the field you picked, a field you farmed before, or one a
; quest sends you to. Quests that want millions only come to people who are far past the 15 bee gate.
MaxBees() {
    if MyBees()                         ; you told it
        return MyBees()
    most := Max(PLACES[S["Field"]].bees, Integer(IniRead(INI, "App", "bees", 0)), 5)
    for t in Quest.tasks {
        if (t.kind = "pollen" && t.fields.Length = 1 && !t.HasProp("petals"))
            most := Max(most, PLACES[t.fields[1]].bees)
        if (t.kind = "pollen" && t.need >= 2000000)
            most := Max(most, 15)
    }
    return most
}
ProvenField(field) {                    ; we really farmed here, so you have the bees for it
    if (PLACES[field].bees > Integer(IniRead(INI, "App", "bees", 0)))
        IniWrite PLACES[field].bees, INI, "App", "bees"
    if (MyBees() && PLACES[field].bees > MyBees())
        S["Bees"] := PLACES[field].bees, SetTimer(SaveSettings, -700)
}
; The fields for each color task, best one first, out of the ones you can get into.
SortFields() {
    bees := MaxBees()
    for t in Quest.tasks {
        if !t.HasProp("color")
            continue
        list := []
        for f, much in YIELD[t.color] {
            if (PLACES[f].bees > bees)
                continue
            at := 1
            while (at <= list.Length && YIELD[t.color][list[at]] >= much)
                at++
            list.InsertAt(at, f)
        }
        t.fields := list
    }
}
; What's left to do, from the quest you picked or from all of them together.
; The quests you selected, first one first. Empty with "all of them" or none
Picked() => S["Quest"] ~= "^(Off|Fastest one|All of them)?$" ? [] : StrSplit(S["Quest"], "|")
ChosenOnly() => Quest.all && Quest.HasProp("order") && S["Quest"] != ALL_QUESTS
InOrder(list) {
    out := []
    for title in Quest.order
        if (q := FindSame(list, title))
            out.Push(q)
    return out
}
QuestNow(list) {
    if !Quest.all
        return FindQuest(list, Quest.title) || ((q := FindQuest(QTab.list, Quest.title)) ? Running1(q) : 0)      ; not pinned? Then the way we last saw it
    out := {title: "All quests", tasks: [], bars: false, complete: list.Length > 0 || ChosenOnly()}, Quest.skipped := ""
    list := list.Clone()
    for q in QTab.list                  ; the ones that aren't pinned on the screen count too
        if !FindSame(list, q.title)
            list.Push(Running1(q))
    mine := ChosenOnly()
    if mine
        list := InOrder(list)
    best := 0, top := -1
    for one in list {                   ; one quest at a time: the most finished one that has something to do right now
        if one.complete
            continue
        out.complete := false, can := [], ready := false
        for t in one.tasks
            if (t.kind != "" && (t.kind != "ant" || AntsOk()))
                can.Push(t), ready := ready || t.kind != "mob" || MobReady(t) <= A_TickCount
            else if (t.pct < 100)
                Quest.skipped .= (Quest.skipped = "" ? "" : ", ") TaskText(t)
        if !can.Length
            continue
        pct := 0, every := one.HasProp("every") ? one.every : one.tasks
        for t in every
            pct += Min(100, t.pct) / every.Length
        score := (ready ? 1000 : 0) + (mine ? 500 - A_Index : pct) + (Quest.HasProp("active") && Quest.active = one.title && !mine ? 15 : 0)
        if (score > top)
            best := one, top := score, out.tasks := can
    }
    if best
        out.title := best.title, Quest.active := best.title
    else
        Quest.active := ""
    return list.Length || mine ? out : 0       ; none of yours left in the list means they are all handed in
}
; Only the quest menu can say that it's done: every task in it says "Complete!", or the quest isn't in there anymore, two times in a row
MenuSaysDone() {
    Status("Checking in the quest menu if it's done"), gone := 0
    loop 4 {
        if !ScanQuests().Length {       ; couldn't read it. That never counts as done
            Wait(800)
            continue
        }
        Quest.check := false
        if (!Quest.all && !FindQuest(QTab.list, Quest.title)) {
            if (++gone >= 2)
                return (Log(Quest.title " isn't in the quest menu anymore"), true)
            continue
        }
        q := QuestNow([])
        if (!q || q.complete)
            return true
        for t in q.HasProp("every") ? q.every : q.tasks      ; the menu's word goes for a while, whatever the small list says
            if (t.pct < 100)
                t.sure := A_TickCount
        Quest.tasks := q.tasks, Quest.newKeys := ""
        Log("Not done yet, the quest menu says: " (q.tasks.Length ? TaskText(q.tasks[1]) " " Floor(q.tasks[1].pct) "%" : "something is left"))
        return false
    }
    Log("Couldn't read the quest menu, so I don't call it done")
    return false
}
ConfirmDone() {
    Quest.gone := 0
    if !MenuSaysDone()
        return false
    Snapshot("quest-done")
    Quest.done := true, Quest.line := "Quest done!", PinOnly("")       ; finished, so off the screen
    return true
}
; Looks at the quest list now and then while farming. Returns true when it's time to leave the field.
; A glance at the quest that's pinned on the side, every 2 seconds and without standing still. It only looks how full the bars are, so that takes
; no time. True when one just got full or went away, so it knows right when to stop
BarsChanged() {
    static at := 0, was := "", odd := 0, told := -99999
    if (A_TickCount - at < 2000)
        return false
    at := A_TickCount, UpdateWindow(), bmp := Grab(windowX "|" windowY "|" Min(windowWidth, 420) "|" windowHeight), bars := full := 0
    if BigMenu(bmp)
        return (Gdip_DisposeImage(bmp), false)
    for q in ReadBoxes(bmp, false)
        for t in q.tasks
            bars++, full += t.pct >= 100
    Gdip_DisposeImage(bmp), now := bars " " full
    if (now = was)
        return (odd := 0, false)
    if (++odd < 2)                      ; something can hang in front of it for a moment, so it has to look the same twice
        return false
    first := was = "", was := now, odd := 0
    if (first || A_TickCount - told < 10000)
        return false
    return (told := A_TickCount, true)
}
QuestTick(force := false) {
    if !Quest.on
        return false
    if (Quest.mob != "") {
        if (Foes.Length && !Foes[1].ghost)
            Quest.saw := true
        if !Quest.until
            Quest.until := Quest.first := Max(A_TickCount, Quest.ready) + 18000    ; mobs show up within seconds, if they're there
        else if (Foes.Length && A_TickCount - Quest.first < 180000)
            Quest.until := Max(Quest.until, A_TickCount + 4000)     ; it's still alive, let the bees finish it
        else if (A_TickCount > Quest.until && Stat.field = Quest.field) {
            ; beaten: it takes a while to come back. Not there: somebody got it before us, look again in a few minutes
            MobSeen[Quest.mob Quest.field] := A_TickCount + (Quest.saw ? MOBS[Quest.mob].wait : Min(MOBS[Quest.mob].wait, 5)) * 60000
            Log(Quest.mob (Quest.saw ? " is beaten in " : " isn't here right now, in ") Quest.field), old := Quest.field
            PickJob()
            if (Quest.field != old)
                return true
        }
    }
    if (!force && Quest.mob = "" && Stat.field = Quest.field)      ; a mob's timer ran out: go and get it
        for t in Quest.tasks
            if (t.kind = "mob" && (at := MobReady(t)) <= A_TickCount && at != Quest.tried) {
                Quest.tried := at, old := Quest.field, PickJob(), Log(MobName(t.mob) " should be back. Going to " Quest.field)
                if (Quest.field != old)
                    return true
                break
            }
    if (!force && BarsChanged())        ; a task just finished: look properly, right now
        Quest.last := 0
    if (!force && A_TickCount - Quest.last < (Quest.gone || Quest.missing ? 1500 : 15000))
        return false
    if (Dirs != "")
        Steer("")                       ; stand still, reading takes a moment
    Quest.last := A_TickCount
    list := ReadQuests()                ; what's pinned on the screen, that's the one it's working on
    if (force && !list.Length)
        list := WholeList()
    q := QuestNow(list)
    if !q {
        if (list.Length && ++Quest.missing >= 8) {
            if force
                throw StopRun("I can't see the quest in your list any more")
            return true                 ; sell first, then look once more from the hive
        }
        return false
    }
    Quest.missing := 0
    if !q.tasks.Length {
        Quest.gone := q.complete || q.HasProp("hint") && q.hint ? 4 : q.bars ? 0 : Quest.gone + 1
        return Quest.gone >= 4          ; four looks in a row. FarmTrip checks again back home
    }
    Quest.gone := 0
    now := TaskKeys(q.tasks)
    if (now != TaskKeys(Quest.tasks)) { ; a task finished, or we misread one. Wait until it reads the same 4 times
        Quest.changed := now = Quest.newKeys ? Quest.changed + 1 : 1, Quest.newKeys := now
        if (Quest.changed < (Quest.all ? 3 : 4)) {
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
            return true                 ; nothing left for us. Sell first, FarmTrip stops at the hive
        return Quest.field != old
    }
    return false
}
TaskPlace(t) => t.kind = "place" ? t.place : t.kind = "mob" || t.kind = "ant" ? t.mob : t.HasProp("color") ? t.color : t.fields.Length ? t.fields[1] : "any"
TaskKeys(tasks) {
    out := ""
    if Quest.all {                      ; many tasks, so only what they need counts, not every number
        kinds := Map()
        for t in tasks
            kinds[t.kind TaskPlace(t)] := 1
        for name, on in kinds
            out .= name " "
        return out
    }
    for t in tasks
        out .= t.kind TaskPlace(t) t.need " "
    return out
}
ShowQuest() {
    sum := 0
    for t in Quest.tasks
        sum += t.pct
    Quest.line := (Quest.all && Quest.active != "" ? Quest.active : Quest.title) "  " Round(sum / Quest.tasks.Length) "%"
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
    static told := 0, wrong := -9999
    if SeesPrompt("makehoney")
        return true
    red := MakingHoney()                ; the red base looks the same from close by, so the words have to be there too
    if (red ? A_TickCount - wrong < 2000 : PromptBlue() < 20)      ; reading takes a moment, so not the same wrong sign at every step
        return false
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 40 "|420|75")
    ok := false, all := ""
    for mode in red ? [0, 100, 85] : [0] {
        text := ""
        try for line in OcrLines(bmp, mode)
            text .= line.text " "
        all .= text "| "
        if (ok := HiveWords(text))
            break
    }
    Gdip_DisposeImage(bmp)
    if (red && !ok)
        wrong := A_TickCount
    if (red && A_TickCount - told > 15000)
        told := A_TickCount, Log("Red at the top, it says: " SubStr(all, 1, 120) (ok ? "-> making honey" : "-> not the hive"))
    return ok
}
