; The Quests tab: your whole quest list, laid out like in the game. Every quest folds open with the + on the right, every task is a bar that
; fills up, and the small face in front says who it's from. What it can't do by itself is gray and says why.
global BEARS := [{name: "Black Bear", fur: 0x3B3A40}, {name: "Brown Bear", fur: 0x9A6237}, {name: "Mother Bear", fur: 0xD9A066}, {name: "Panda Bear", fur: 0xF3F3F1, ears: 0x2A2A2E}
    , {name: "Science Bear", fur: 0x8C97A8}, {name: "Polar Bear", fur: 0xE8F4FB}, {name: "Spirit Bear", fur: 0x9AE0D2}, {name: "Honey Bee", fur: 0xFFC93A, bee: true}
    , {name: "Bucko Bee", fur: 0x4C93F0, bee: true}, {name: "Riley Bee", fur: 0xF0564C, bee: true}, {name: "Dapper Bear", fur: 0x92735E}, {name: "Onett", fur: 0xC8D2DA, other: true}, {name: "Robo Bear", fur: 0x6F7C86}, {name: "Gummy Bear", fur: 0xF2A3D0}, {name: "Sun Bear", fur: 0xE8B04A}, {name: "Bee Bear", fur: 0xE9C24D}, {name: "Others", fur: 0xB9A4E8, other: true}]
global QTAB_H := 392, QLIST_H := 340, QMAX := 40
global QTab := {list: [], open: Map(), note: "", at: "", heads: [], signs: [], only: [], go: 0, read: 0, move: 0, tall: 0, busy: false}

BuildQuestTab() {
    QTab.move := Spring(0, 260, 30)
    QTab.go := AddBtn("Do my quests", 0, 0, QuestsGo, "chip", 0x7BDD25, 0x4E9414), QTab.go.tab := "Quests"
    QTab.read := AddBtn("Read quests", 0, 0, LoadQuests, "chip"), QTab.read.tab := "Quests"
    loop QMAX {
        b := AddBtn("", 0, 0, FoldQuest.Bind(A_Index), "sign", 0xFF9D14), b.tab := "Quests", b.n := A_Index, QTab.signs.Push(b)
        b := AddBtn("", 0, 0, FoldQuest.Bind(A_Index), "card"), b.tab := "Quests", b.n := A_Index, QTab.heads.Push(b)
        b := AddBtn("", 0, 0, PickCard.Bind(A_Index), "chip", 0xF7E98A, 0xC9B43A), b.tab := "Quests", QTab.only.Push(b)
    }
    OnMessage(0x20A, QuestWheel), LoadSaved()
}
QuestWheel(w, l, msg, hwnd) {
    if (hwnd != Menu1.Hwnd || Ui.tab != "Quests")
        return
    notch := (w >> 16 & 0xFFFF) > 0x7FFF ? 1 : -1
    QTab.move.to := Max(0, Min(Max(0, QTab.tall - QLIST_H), QTab.move.to + notch * 62)), Wake()
}
FoldQuest(n) {
    if (n <= QTab.list.Length)
        q := QTab.list[n], QTab.open[q.title] := !QTab.open.Get(q.title, true), Wake()
}
; One button: works on everything it can, hands in what's done, and gets new ones from the bears that never run out
QuestsGo() {
    if (Running || Starting || QTab.busy)
        return StopMacro("Stopped")
    PickQuest(ALL_QUESTS), S["Extras"] := "On", SaveSettings(), StartMacro()
}
PickQuest(title) {
    S["Quest"] := title
    if (!NoQuest() && S["Goal"] != GOALS[1])
        S["Goal"] := GOALS[1], GoalSwitched()
    SetTimer(SaveSettings, -700), ShowRows()
}
PickCard(n) {                           ; only this one. Again: let go of it
    if (n <= QTab.list.Length && !Running)
        q := QTab.list[n], PickQuest(S["Quest"] = q.title ? "Off" : q.title)
}
; Who a quest comes from. Only Black Bear's have no name in front
BearOf(title) {
    if (q := BookQuest(title))
        for b in BEARS
            if (b.name = q.who)
                return A_Index
    for b in BEARS
        if (A_Index < BEARS.Length && (Near(SubStr(title, 1, StrLen(b.name) + 1), b.name) <= 2 || InStr(title, b.name)))
            return A_Index
    for name in OTHER_GIVERS
        if InStr(title, name)
            return BEARS.Length
    plain := Trim(RegExReplace(title, "\s*\d+\s*$"))
    for name in BLACK_QUESTS
        if (Near(plain, name) <= Max(1, StrLen(name) // 6))
            return 1
    return BEARS.Length
}
; ---------------------------------------------------------------- reading all of it
LoadQuests() {
    global BusySince
    if Running
        return (QTab.note := "It's working right now. Press Stop first", Wake())
    if QTab.busy
        return
    if !UpdateWindow()
        return (QTab.note := "Open Roblox first", Wake())
    QTab.busy := true, BusySince := A_TickCount, QTab.note := "Reading... hands off for a few seconds", Wake()
    try {
        WinActivate(S["Target"]), WinWaitActive(S["Target"], , 2), FindOffset(), Sleep(150)
        QTab.note := ScanQuests().Length ? "" : "I can't see your quest list. Try once more"
    } catch StopRun
        QTab.note := "Stopped"
    catch Error as e
        LogError(e), QTab.note := "That didn't work, try again"
    finally
        QTab.busy := false
    Wake()
}
; Opens the quest menu, goes to the top, scrolls through all of it and closes it again. Returns every quest and keeps them in the tab
ScanQuests() {
    if !OpenQuests() {
        Snapshot("no-quest-menu"), Log("The quest menu didn't open")
        return []
    }
    PointAt(150, offsetY + 300)
    loop 50
        Click("WheelUp 1"), Nap(12)
    Nap(450), all := [], before := "", same := 0
    loop 60 {
        UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), now := ""
        for q in ReadMenu(bmp, false) { ; the words only get read when the page moved
            now .= q.a " "
            for t in q.tasks
                now .= t.b "-" Round(t.pct) " "
        }
        same := now = before ? same + 1 : 0, before := now
        if !same {
            if (S["Debug"] && A_Index <= 12)
                Snapshot("quest-menu-" A_Index)
            AddPage(all, ReadMenu(bmp))
        }
        Gdip_DisposeImage(bmp)
        if (same >= 2)
            break
        QTab.note := "Reading... " all.Length " quests so far", Wake()
        PointAt(150, offsetY + 300), Click("WheelDown 1"), Nap(same ? 500 : 350)
    }
    CloseQuests(), i := all.Length
    while (i > 0)                       ; a name without any task isn't worth showing
        (!all[i].tasks.Length && !all[i].complete) && all.RemoveAt(i), i--
    if all.Length {
        for q in all
            q.who := WhoGave(q)
        LogQuests(all), KeepQuests(all), ScanAt(A_TickCount)
    }
    QTab.note := ""
    return all
}
; The face next to a quest's name is its icon here. It stays on this PC
FaceName(title) => "from your game\" RegExReplace(title, "[^\w ]")
KeepFace(q) {
    DirCreate "pictures\from your game"
    if (q.face && !FileExist("pictures\" FaceName(q.title) ".png"))
        Gdip_SaveBitmapToFile(q.face, "pictures\" FaceName(q.title) ".png")
}
ScanAt(now := 0) {
    static at := -999999
    return now ? at := now : at
}
; Every quest there is, as it stands right now. For at the hive, because it takes a few seconds
WholeList(old := 15000) {
    if (A_TickCount - ScanAt() > old)
        ScanQuests()
    list := []
    for q in QTab.list
        list.Push(Running1(q))
    return list
}
Running1(q) {                           ; the way the working part wants it: tasks are what's left
    one := {title: q.title, y: 0, tasks: Left(q.tasks), every: q.tasks, complete: q.complete, bars: false, who: q.who}
    if q.HasProp("talk")
        one.talk := q.talk
    return one
}
; Who gave it: "Talk to ..." says it, or the title
WhoGave(q) {
    if q.HasProp("talk")
        for b in BEARS
            if (A_Index < BEARS.Length && Near(q.talk, b.name) <= 1)
                return A_Index
    return BearOf(q.title)
}
; Puts a page of the menu with the ones before it. A quest shows up on several pages, and a long one never fits on a single one: then its name is
; already off the top while its last tasks come in. Those belong to the quest right before the first name on this page
AddPage(all, page) {
    for i, q in page {
        if q.face
            (q.title != "") && KeepFace(q), Gdip_DisposeImage(q.face), q.face := 0
        if (q.title != "") {
            old := 0
            for one in all
                if (one.title = q.title || Letters(StrLower(one.title), StrLower(q.title)) <= StrLen(q.title) // 8)
                    old := one
            if !old
                all.Push(q)
            else
                MoreTasks(old, q)
            continue
        }
        at := all.Length
        if (page.Length > i)
            for k, one in all
                if (one.title = page[i + 1].title)
                    at := k - 1
        if at
            MoreTasks(all[at], q)
    }
}
MoreTasks(old, q) {
    if (q.complete)
        old.complete := true, old.tasks := [], old.talk := q.HasProp("talk") ? q.talk : ""
    for t in q.tasks {
        known := false
        for have in old.tasks
            if (TaskText(have) = TaskText(t) && have.need = t.need)
                known := true, have.pct := t.pct, have.have := t.have
        if !known
            old.tasks.Push(t)
    }
}
; The same quest shows up on every page while scrolling, sometimes cut off at the edge. The reading with the most tasks is the whole one
AddQuest(all, q) {
    for i, old in all
        if (Near(old.title, q.title) <= Max(2, StrLen(q.title) // 5)) {
            if (q.tasks.Length > old.tasks.Length || q.complete)
                all[i] := q
            return
        }
    all.Push(q)
}
; ---------------------------------------------------------------- remembering
KeepQuests(list, save := true) {
    for q in list
        CountUp(q)
    loop list.Length - 1 {              ; the most finished one on top
        i := A_Index + 1
        while (i > 1 && list[i].pct > list[i - 1].pct)
            t := list[i], list[i] := list[i - 1], list[i - 1] := t, i--
    }
    QTab.list := list
    if save
        QTab.at := A_Now, SaveQuests()
    Wake()
}
; How far the whole quest is, what it can't do, and how long the rest takes
CountUp(q) {
    sum := q.no := 0
    for t in q.tasks
        sum += Min(100, t.pct), q.no += t.kind = "" && t.pct < 100
    q.pct := q.complete ? 100 : q.tasks.Length ? sum / q.tasks.Length : 0
    q.can := q.complete || q.tasks.Length && !q.no
    rest := {tasks: Left(q.tasks)}, q.left := q.can && !q.complete && rest.tasks.Length ? Minutes(rest) : -1
    for t in rest.tasks                 ; nobody knows how fast a token shows up, so no made up time
        if (t.kind = "pollen" && Near(t.text, "Pollen") > 1)
            q.left := -1
    if !q.HasProp("who")
        q.who := BearOf(q.title)
}
Left(tasks) {                           ; what isn't finished yet
    out := []
    for t in tasks
        (t.pct < 100) && out.Push(t)
    return out
}
; While it works it keeps looking at the list, so the bars move along
SeenQuests(list) {
    if !QTab.list.Length
        return
    for q in list
        for i, old in QTab.list
            if (Near(old.title, q.title) <= Max(1, StrLen(q.title) // 8) && (q.complete || q.every.Length >= old.tasks.Length)) {
                old.complete := q.complete, old.tasks := q.complete ? [] : q.every, CountUp(old)
                break
            }
    Wake()
}
SaveQuests() {
    text := "at`t" QTab.at "`n"
    for q in QTab.list {
        text .= "quest`t" q.title "`t" BEARS[q.who].name "`t" (q.complete ? 1 : 0) "`n"
        for t in q.tasks
            text .= "task`t" t.text "`t" t.have "`t" t.need "`t" Round(t.pct, 1) "`n"
    }
    try FileOpen("quests.txt", "w", "UTF-8").Write(text)
}
LoadSaved() {
    if !FileExist("quests.txt")
        return
    list := []
    try loop parse FileRead("quests.txt", "UTF-8"), "`n", "`r" {
        p := StrSplit(A_LoopField, "`t")
        if (p[1] = "at")
            QTab.at := p[2]
        else if (p[1] = "quest") {
            q := {title: p[2], who: BEARS.Length, complete: p[4] = "1", tasks: []}, list.Push(q)
            for b in BEARS
                if (b.name = p[3])
                    q.who := A_Index
        } else if (p[1] = "task")
            t := {text: p[2]}, ReadTask(t), t.have := Integer(p[3]), t.need := Integer(p[4]), t.pct := Number(p[5]), list[list.Length].tasks.Push(t)
    }
    KeepQuests(list, false)
}
TimeLeft(m) => m < 0 ? "" : m < 1 ? "under 1 min" : m < 60 ? "about " Round(m) " min" : m < 1440 ? "about " Round(m / 60, m < 600 ? 1 : 0) " h" : "about " Round(m / 1440, 1) " days"
Ago(at) => at = "" ? "" : (m := DateDiff(A_Now, at, "Minutes")) < 1 ? "just now" : m < 60 ? m " min ago" : Round(m / 60) " h ago"
; ---------------------------------------------------------------- drawing
QuestSig() {
    s1 := S["Quest"] " " QTab.note " " QTab.move.v " " Running Starting QTab.busy " " QTab.list.Length " " Ago(QTab.at) " " Looks(QTab.go) Looks(QTab.read)
    for q in QTab.list {
        s1 .= QTab.open.Get(q.title, true) Round(q.pct, 1) q.complete Round(q.left)
        if (A_Index <= QMAX)
            s1 .= Looks(QTab.only[A_Index]) Looks(QTab.heads[A_Index]) Looks(QTab.signs[A_Index])
    }
    return s1
}
PaintQuests(gfx, y, open) {
    a := 255 * open ** 2
    if (open < 0.05)
        return
    on := Running || Starting || QTab.busy, QTab.go.text := on ? "Stop" : "Do my quests"
    QTab.go.face := on ? 0xE8503C : 0x7BDD25, QTab.go.lip := on ? 0x9C2A1B : 0x4E9414
    PaintBtn(gfx, QTab.go, 14, y, 216, 30, 15, a), PaintBtn(gfx, QTab.read, 240, y, 106, 30, 12, a)
    top := y + 42, keep := Clip(gfx, 8, top, 344, QLIST_H), yy := top + 2 - QTab.move.v
    for q in QTab.list {
        if (A_Index > QMAX)
            break
        yy := PaintQuest(gfx, q, A_Index, yy, top, a)
    }
    Unclip(gfx, keep), QTab.tall := yy + QTab.move.v - top
    if (QTab.move.to > Max(0, QTab.tall - QLIST_H))
        QTab.move.to := Max(0, QTab.tall - QLIST_H)
    loop QMAX - Min(QMAX, QTab.list.Length)
        i := QMAX + 1 - A_Index, QTab.heads[i].w := QTab.signs[i].w := QTab.only[i].w := 0
    if (QTab.tall > QLIST_H)            ; where you are in the list
        RoundBox(gfx, 0x8A7A1C, 353, top + QTab.move.v / QTab.tall * QLIST_H, 4, QLIST_H * QLIST_H / QTab.tall, 2, 150 * a / 255)
    if !QTab.list.Length
        loop parse QTab.note != "" ? QTab.note : "Have Roblox open and click Read quests.|It opens your quest menu, scrolls through|all of it and shows it here.", "|"
            Write_(gfx, A_LoopField, 20, top + 90 + A_Index * 20, 320, 20, 13, 0x6B5E10, a)
}
; One quest: the name, how far it is, and the tasks when it's open. Returns where the next one goes
PaintQuest(gfx, q, n, y, top, a) {
    bar := QTab.heads[n], sign := QTab.signs[n], isOpen := QTab.open.Get(q.title, true), me := S["Quest"] = q.title, live := y + 34 > top && y < top + QLIST_H
    inside := y + 17 > top && y + 17 < top + QLIST_H          ; what's scrolled out can't be clicked
    bar.x := 12, bar.y := y, bar.w := inside ? 302 : 0, bar.h := 34, sign.w := 0, only := QTab.only[n], only.w := 0
    if live {
        lift := 1.5 * bar.hot.v - 2 * bar.press.v
        RoundBox(gfx, 0x5A4306, 13, y + 4, 334, 33, 9, 55 * a / 255)
        if me
            RoundBox(gfx, 0xFF9D14, 10, y - 2 - lift, 340, 38, 11, a)
        RoundBox(gfx, Mix(0xF1F4F6, 0xFFFFFF, bar.hot.v), 12, y - lift, 336, 34, 9, a)
        if (pic := Picture(FaceName(q.title)))
            DrawPicture(gfx, pic, 15, y + 3 - lift, 28, 28, a)
        else
            Head(gfx, 29, y + 17 - lift, 11, BEARS[q.who], a)
        clip1 := Clip(gfx, 46, Max(top, y - 3), 164, 40)
        Write_(gfx, q.title, 46, y + 1 - lift, 300, 19, StrLen(q.title) > 24 ? 11 : 13, 0x1F2A30, a, 0)
        Write_(gfx, q.complete ? "Done, ready to hand in" : q.no ? q.no = q.tasks.Length ? "I can't do this one" : q.no " of " q.tasks.Length " need you" : q.left >= 0 ? TimeLeft(q.left) : Left(q.tasks).Length " to go", 46, y + 18 - lift, 240, 13, 10
            , q.complete ? 0x3F8F12 : q.no ? 0xB0452F : 0x6F7B84, a, 0)
        Unclip(gfx, clip1)
        GoalBar(gfx, 214, y + 8 - lift, 98, 18, q.pct, q.complete ? 0x58C322 : 0x7DC852, 7, a), Write_(gfx, Floor(q.pct) "%", 214, y + 8 - lift, 98, 18, 12, 0x1F2A30, a)
        if inside
            sign.x := 318, sign.y := y + 4, sign.w := 26, sign.h := 26
        d := 11 + sign.hot.v - sign.press.v + sign.wob.v
        Gdip_FillEllipse(gfx, Brush(0xB07515, a), 331 - d, y + 18.5 - d - lift, d * 2, d * 2), Gdip_FillEllipse(gfx, Brush(Mix(0xFF9D14, 0xFFC04D, sign.hot.v), a), 331 - d, y + 17 - d - lift, d * 2, d * 2)
        RoundBox(gfx, 0xFFFFFF, 325, y + 15.4 - lift, 12, 3.2, 1.5, a)
        if !isOpen
            RoundBox(gfx, 0xFFFFFF, 329.4, y + 11 - lift, 3.2, 12, 1.5, a)
    }
    y += 40
    if !isOpen
        return y
    if (q.complete || !q.tasks.Length) {
        if (y + 24 > top && y < top + QLIST_H)
            GoalBar(gfx, 20, y - 2, 320, 24, 100, 0x7DC852, 6, a), Write_(gfx, "Complete! Talk to " (BEARS[q.who].HasProp("other") ? "them" : BEARS[q.who].name), 20, y - 2, 320, 24, 12, 0x1F2A30, a)
        return y + 30
    }
    for t in q.tasks {
        no := t.kind = "" && t.pct < 100, text := TaskText(t), two := StrLen(text) > 46, h := (no ? 38 : 26) + (two ? 13 : 0)
        if (y + h > top && y < top + QLIST_H) {
            GoalBar(gfx, 20, y - 2, 320, h, t.pct, no ? 0xA9B0A4 : 0x7DC852, 6, a, no ? 0xC9C3B8 : 0xE08474)
            num := t.need > 1 || t.have ? Brief(t.have) "/" Brief(t.need) : Floor(t.pct) "%"
            clip1 := Clip(gfx, 24, Max(top, y - 2), 236, h)
            if two {
                cut := InStr(text, " ", , Min(46, StrLen(text)) - StrLen(text) - 1)
                Write_(gfx, SubStr(text, 1, cut - 1), 28, y + 1, 420, 15, 10, 0x1F2A30, a, 0), Write_(gfx, SubStr(text, cut + 1), 28, y + 14, 420, 15, 10, 0x1F2A30, a, 0)
            } else
                Write_(gfx, text, 28, y - 1, 420, 23, StrLen(text) > 38 ? 10 : 12, 0x1F2A30, a, 0)
            Unclip(gfx, clip1), Write_(gfx, num, 256, y - 1, 90, 23 + (two ? 13 : 0), StrLen(num) > 10 ? 10 : 12, 0x1F2A30, a)
            if no
                Write_(gfx, "Can't do: " (t.HasProp("why") ? t.why : "I don't know this kind of task"), 28, y + (two ? 32 : 19), 306, 14, 10, 0x8A2F1E, a, 0)
        }
        y += h + 4
    }
    if (q.can && !Running) {
        if (y + 22 > top && y < top + QLIST_H) {
            only.text := me ? "Only this one: on" : "Only do this one", only.face := me ? 0x7BDD25 : 0xF7E98A, only.lip := me ? 0x4E9414 : 0xC9B43A
            PaintBtn(gfx, only, 110, y, 140, 20, 10, a)
            if !(y + 11 > top && y + 11 < top + QLIST_H)
                only.w := 0
        }
        y += 30
    }
    return y + 6
}
GoalBar(gfx, x, y, w, h, pct, rgb, r, a, back := 0xD9DDE0) {
    RoundBox(gfx, back, x, y, w, h, r, a)
    if (pct > 0)                        ; rounded with the bar, cut off where it is now
        keep := Clip(gfx, x, y, w * Min(100, pct) / 100, h), RoundBox(gfx, rgb, x, y, w, h, r, a), Unclip(gfx, keep)
}
Brief(n) => n >= 1000000 ? RegExReplace(Round(Floor(n / 100000) / 10, 1), "\.0$") "m" : n >= 10000 ? Floor(n / 1000) "k" : String(n)
; A plain cartoon head: round face, two ears, a snout. Bees get stripes and feelers instead
Head(gfx, x, y, r, who, a) {
    if (pic := Picture(who.name))
        return DrawPicture(gfx, pic, x - r * 1.05, y - r * 1.05, r * 2.1, r * 2.1, a)
    dot := (cx, cy, rx, ry, rgb) => Gdip_FillEllipse(gfx, Brush(rgb, a), x + cx * r - rx * r, y + cy * r - ry * r, 2 * rx * r, 2 * ry * r)
    dark := 0x1B1710, fur := who.fur, edge := Mix(fur, 0x1B1710, 0.35)
    if who.HasProp("other") {
        dot(0, 0, 1, 1, edge), dot(0, 0, 0.88, 0.88, fur), Write_(gfx, "?", x - r, y - r, 2 * r, 2 * r, Round(r * 1.3), 0xFFFFFF, a)
        return
    }
    if who.HasProp("bee") {
        dot(-0.45, -1.05, 0.16, 0.16, dark), dot(0.45, -1.05, 0.16, 0.16, dark), dot(-0.95, -0.2, 0.42, 0.6, 0xE4F5FF), dot(0.95, -0.2, 0.42, 0.6, 0xE4F5FF)
        dot(0, 0, 0.92, 0.92, edge), dot(0, 0, 0.8, 0.8, fur), RoundBox(gfx, dark, x - 0.66 * r, y + 0.34 * r, 1.32 * r, 0.24 * r, 0.1 * r, a)
        dot(-0.3, -0.12, 0.13, 0.2, dark), dot(0.3, -0.12, 0.13, 0.2, dark)
        return
    }
    ear := who.HasProp("ears") ? who.ears : fur
    for side in [-1, 1]
        dot(side * 0.68, -0.68, 0.4, 0.4, Mix(ear, 0x1B1710, 0.35)), dot(side * 0.68, -0.68, 0.3, 0.3, ear)
    dot(0, 0.05, 1, 0.94, edge), dot(0, 0.05, 0.88, 0.82, fur)
    light := Mix(fur, 0xFFFFFF, 0.55), dot(0, 0.42, 0.44, 0.34, light), dot(0, 0.28, 0.16, 0.12, dark)
    eye := (fur >> 8 & 255) < 90 ? 0xFFFFFF : dark
    dot(-0.36, -0.1, 0.12, 0.15, eye), dot(0.36, -0.1, 0.12, 0.15, eye)
}
QuestFoot() {
    if (QTab.note != "")
        return QTab.note
    if NoQuest()
        return QTab.at = "" ? "Click a quest to open it" : "Read " Ago(QTab.at) ". Click a quest to open it"
    for q in QTab.list
        if (q.title = S["Quest"])
            return "Only this one: " Short(q.title)
    return S["Quest"] = ALL_QUESTS ? "Does all it can, hands in and gets new ones" : "Only: " Short(S["Quest"])
}
