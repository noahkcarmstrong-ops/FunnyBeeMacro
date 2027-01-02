; The Quests tab: your whole quest list, laid out like in the game. Every quest folds open with the + on the right, every task is a bar that
; fills up, and the small face in front says who it's from. What it can't do by itself is gray and says why.
global BEARS := [{name: "Black Bear"}, {name: "Brown Bear"}, {name: "Mother Bear"}, {name: "Panda Bear"}
    , {name: "Science Bear"}, {name: "Polar Bear"}, {name: "Spirit Bear"}, {name: "Honey Bee"}
    , {name: "Bucko Bee"}, {name: "Riley Bee"}, {name: "Dapper Bear"}, {name: "Onett", other: true}, {name: "Robo Bear"}, {name: "Gummy Bear"}, {name: "Sun Bear"}, {name: "Bee Bear"}, {name: "Others", other: true}]
global QTAB_H := 392, QLIST_H := 302, QMAX := 40
global QTab := {list: [], open: Map(), note: "", at: "", heads: [], signs: [], only: [], all: 0, allBtn: 0, read: 0, move: 0, tall: 0, busy: false, part: 0}

BuildQuestTab() {
    QTab.move := Spring(0, 260, 30)
    QTab.allBtn := AddBtn("Select", 0, 0, PickAll, "chip"), QTab.allBtn.tab := "Quests"
    QTab.all := AddBtn("", 0, 0, PickAll, "card"), QTab.all.tab := "Quests"
    QTab.read := AddBtn("Read quests", 0, 0, LoadQuests, "chip"), QTab.read.tab := "Quests"
    loop QMAX {
        b := AddBtn("", 0, 0, FoldQuest.Bind(A_Index), "sign", 0xFF9D14), b.tab := "Quests", b.n := A_Index, QTab.signs.Push(b)
        b := AddBtn("", 0, 0, PickCard.Bind(A_Index), "chip"), b.tab := "Quests", QTab.only.Push(b)
        b := AddBtn("", 0, 0, PickCard.Bind(A_Index), "card"), b.tab := "Quests", b.n := A_Index, QTab.heads.Push(b)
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
        q := QTab.list[n], QTab.open[q.title] := !QTab.open.Get(q.title, false), Wake()
}
; Selecting only says what Start will do. Once more lets go of it
PickAll() => Picks(ALL_QUESTS)
JoinPicks(list) {
    text := ""
    for title in list
        text .= (text = "" ? "" : "|") title
    return text = "" ? "Off" : text
}
; Which one it is in the order you clicked them. 0: not selected
PickedAt(title) {
    for one in Picked()
        if (one = title)
            return A_Index
    return 0
}
Nth(n) => n (Mod(n, 100) ~= "^1[123]$" ? "th" : Map(1, "st", 2, "nd", 3, "rd").Get(Mod(n, 10), "th"))
; Every quest you click joins the end of the line. Clicking it again takes it out
Picks(title) {
    if (Running || Starting)
        return Tell("Press Stop first. Then you can select something else.")
    if (title = ALL_QUESTS)
        on := S["Quest"] != title, new := on ? title : "Off"
    else {
        list := Picked(), at := PickedAt(title), on := !at
        at ? list.RemoveAt(at) : list.Push(title)
        new := JoinPicks(list)
    }
    if on
        S["Extras"] := "On"             ; it may hand in what's done
    PickQuest(new)
}
PickQuest(title) {
    S["Quest"] := title
    if (!NoQuest() && S["Goal"] != GOALS[1])
        S["Goal"] := GOALS[1], GoalSwitched()
    SetTimer(SaveSettings, -700), ShowRows()
}
PickCard(n) {
    if (n > QTab.list.Length)
        return
    q := QTab.list[n]
    return Doable(q) || q.complete ? Picks(q.title) : FoldQuest(n)       ; can't do it? Then show why
}
; Is there anything left in it that it can do by itself
Doable(q) => !q.complete && q.tasks.Length && q.no < Left(q.tasks).Length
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
        QTab.note := ScanQuests().Length ? "" : "I can't see your quest list. Try once more", SameQuest()
    } catch StopRun
        QTab.note := "Stopped"
    catch Error as e
        LogError(e), QTab.note := "That didn't work, try again"
    finally
        QTab.busy := false
    Wake()
}
; The selected one may be handed in by now, or read with a letter different
SameQuest() {
    if (!QTab.list.Length || !Picked().Length)
        return
    left := []
    for title in Picked()
        for q in QTab.list
            if SameTitle(q.title, title) {
                left.Push(q.title)
                break
            }
    PickQuest(JoinPicks(left))
}
; Opens the quest menu, goes to the top, scrolls through all of it and closes it again. Returns every quest and keeps them in the tab
ScanQuests() {
    if !OpenQuests() {
        Snapshot("no-quest-menu"), Log("The quest menu didn't open")
        return []
    }
    t0 := A_TickCount, QTab.part := 0
    if (shots := MenuPhotos()) {
        CloseQuests(), t1 := A_TickCount, QTab.note := "Got it. Reading it now, your mouse is free", all := ReadPhotos(shots)
        Log("Read " all.Length " quests: " shots.bmps.Length " pictures in " Round((t1 - t0) / 1000, 1) " s, the words in " Round((A_TickCount - t1) / 1000, 1) " s")
    } else
        all := ScanSlow()
    i := all.Length
    while (i > 0)                       ; a name without any task isn't worth showing
        (!all[i].tasks.Length && !all[i].complete) && all.RemoveAt(i), i--
    if all.Length {
        for q in all {
            q.who := WhoGave(q)
            if (q.who < BEARS.Length && FileExist(was := "pictures\" FaceName(q.title) ".png"))       ; the same face for whoever gave it
                try FileCopy was, "pictures\from your game\" BEARS[q.who].name ".png", true
        }
        LogQuests(all), KeepQuests(all), ScanAt(A_TickCount)
    }
    QTab.note := ""
    return all
}
; One notch at a time, and it reads every page. Only for when the pictures don't fit together
ScanSlow() {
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
    CloseQuests()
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
; Every quest there is. It remembers them, so the menu only gets read again when they're an hour old, or right away with 0: after handing one in
; or getting a new one. How far the quest it's working on is comes from the one that's pinned on the screen
WholeList(minutes := 60) {
    known := 99999
    try known := DateDiff(A_Now, QTab.at, "Minutes")
    if (!QTab.list.Length || !minutes || known >= minutes)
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
    Rank := (q) => q.pct + (q.complete ? 400 : Doable(q) ? 200 : 0)
    loop list.Length - 1 {              ; the most finished one on top, and what it can't do at the bottom
        i := A_Index + 1
        while (i > 1 && Rank(list[i]) > Rank(list[i - 1]))
            t := list[i], list[i] := list[i - 1], list[i - 1] := t, i--
    }
    QTab.list := list
    if save
        QTab.at := A_Now, SaveQuests()
    Wake()
}
; How far the whole quest is, what it can't do, and how long the rest takes
CountUp(q) {
    if (q.tasks.Length && !Left(q.tasks).Length)      ; every single task is done, so the quest is
        q.complete := true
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
    s1 := S["Quest"] S["Field"] (Running && Quest.on && Quest.HasProp("active") ? Quest.active : "") " " QTab.note " " QTab.part " " QTab.move.v " " Running Starting QTab.busy " " QTab.list.Length " " Ago(QTab.at) " " Looks(QTab.all) Looks(QTab.allBtn) Looks(QTab.read)
    for q in QTab.list {
        s1 .= QTab.open.Get(q.title, false) Round(q.pct, 1) q.complete Round(q.left)
        if (A_Index <= QMAX)
            s1 .= Looks(QTab.only[A_Index]) Looks(QTab.heads[A_Index]) Looks(QTab.signs[A_Index])
    }
    return s1
}
PaintQuests(gfx, y, open) {
    a := 255 * open ** 2
    if (open < 0.05)
        return
    Write_(gfx, "Select quests in your order", 16, y, 224, 27, 12, 0x1F2A30, a, 0)
    QTab.read.text := QTab.busy ? QTab.part ? "Reading " QTab.part "%" : "Reading..." : QTab.list.Length ? "Refresh" : "Read quests"
    PaintBtn(gfx, QTab.read, 242, y, 104, 25, 11, a)
    QuestCard(gfx, QTab.all, 12, y + 34, S["Quest"] = ALL_QUESTS, a), yy := y + 34
    Write_(gfx, "All my quests", 22, yy + 3, 220, 20, 14, 0x1F2A30, a, 0), Write_(gfx, "Does them, hands them in, gets new ones", 22, yy + 22, 232, 14, 10, 0x6F7B84, a, 0)
    SelectBtn(gfx, QTab.allBtn, yy + 9, S["Quest"] = ALL_QUESTS, a, Running ? "Doing it" : "Selected")
    top := y + 84, keep := Clip(gfx, 8, top, 344, QLIST_H), yy := top + 2 - QTab.move.v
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
        loop parse QTab.note != "" ? QTab.note : "Your quests show up here.|Have Roblox open and click Read quests.", "|"
            Write_(gfx, A_LoopField, 20, top + 80 + A_Index * 20, 320, 20, 13, 0x6B5E10, a)
}
; The box behind a quest. The one you selected is green
QuestCard(gfx, b, x, y, on, a) {
    b.x := x, b.y := y, b.w := 336, b.h := 44
    if !Theme.flat
        RoundBox(gfx, 0x5A4306, x + 1, y + 4, 334, 43, 10, 55 * a / 255)
    RoundBox(gfx, Lit(on ? 0xC9F58A : 0xF1F4F6, b.hot.v, on), x, y, 336, 44, 10, a)
}
SelectBtn(gfx, b, y, on, a, says) {
    b.text := on ? says : "Select", b.face := on ? 0x7BDD25 : 0xFF9D14, b.lip := on ? 0x4E9414 : 0xB07515, b.ink := on ? 0x0F3300 : 0x3B2300
    PaintBtn(gfx, b, 266, y, 74, 25, 10, a)
}
; One quest: the name, how far it is and its Select button. The arrow shows the tasks. Returns where the next one goes
PaintQuest(gfx, q, n, y, top, a) {
    bar := QTab.heads[n], sign := QTab.signs[n], only := QTab.only[n], isOpen := QTab.open.Get(q.title, false), me := PickedAt(q.title)
    inside := y + 22 > top && y + 22 < top + QLIST_H          ; what's scrolled out can't be clicked
    bar.w := sign.w := only.w := 0
    if (y + 48 > top && y < top + QLIST_H) {
        QuestCard(gfx, bar, 12, y, me, a)
        if (pic := Picture(FaceName(q.title)))
            DrawPicture(gfx, pic, 17, y + 7, 28, 28, a)
        else
            Head(gfx, 31, y + 21, 11, BEARS[q.who], a)
        clip1 := Clip(gfx, 50, Max(top, y), 186, Max(0, Min(44, top + QLIST_H - y)))
        Write_(gfx, q.title, 50, y + 3, 300, 18, StrLen(q.title) > 24 ? 11 : 13, 0x1F2A30, a, 0)
        Write_(gfx, q.complete ? "Done! Ready to hand in" : Floor(q.pct) "%" (!Doable(q) ? "  -  you have to do this" : q.no ? "  -  " q.no " of " q.tasks.Length " need you" : q.left >= 0 ? "  -  " TimeLeft(q.left) : ""), 50, y + 20, 240, 13, 10
            , q.complete ? 0x3F8F12 : Doable(q) ? 0x6F7B84 : 0xB0452F, a, 0)
        Unclip(gfx, clip1)
        GoalBar(gfx, 50, y + 35, 186, 4, q.pct, q.complete ? 0x58C322 : 0x7DC852, 2, a)
        cx := 250, cy := y + 21, d := 4.5      ; the arrow: points down when the tasks are out
        Gdip_FillPolygon(gfx, Brush(Mix(0x6F7B84, 0x1F2A30, sign.hot.v), a), isOpen ? [[cx - d, cy - d * 0.6], [cx + d, cy - d * 0.6], [cx, cy + d * 0.9]] : [[cx - d * 0.6, cy - d], [cx + d * 0.9, cy], [cx - d * 0.6, cy + d]])
        if (Doable(q) || q.complete)
            SelectBtn(gfx, only, y + 9, me, a, Running && Quest.on && SameTitle(Quest.all ? Quest.active : Quest.title, q.title) ? "Doing it" : Picked().Length > 1 ? Nth(me) : "Selected")
        else
            Write_(gfx, "Can't do", 262, y, 82, 44, 11, 0xB0452F, a)
        if inside
            sign.x := 238, sign.y := y + 6, sign.w := 24, sign.h := 30
        else
            bar.w := only.w := 0
    }
    y += 50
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
    return y + 6
}
GoalBar(gfx, x, y, w, h, pct, rgb, r, a, back := 0xD9DDE0) {
    RoundBox(gfx, back, x, y, w, h, r, a)
    if (pct > 0)                        ; rounded with the bar, cut off where it is now
        keep := Clip(gfx, x, y, w * Min(100, pct) / 100, h), RoundBox(gfx, rgb, x, y, w, h, r, a), Unclip(gfx, keep)
}
Brief(n) => n >= 1000000 ? RegExReplace(Round(Floor(n / 100000) / 10, 1), "\.0$") "m" : n >= 10000 ? Floor(n / 1000) "k" : String(n)
; No picture of this one yet: just a letter, nothing drawn
Head(gfx, x, y, r, who, a) {
    if (pic := Picture(who.name))
        return DrawPicture(gfx, pic, x - r * 1.05, y - r * 1.05, r * 2.1, r * 2.1, a)
    Gdip_FillEllipse(gfx, Brush(0x8FA3AE, a), x - r, y - r, 2 * r, 2 * r), Write_(gfx, who.name = "Others" ? "?" : SubStr(who.name, 1, 1), x - r, y - r, 2 * r, 2 * r, Round(r * 1.1), 0xFFFFFF, a)
}
PicksText() {
    list := Picked(), n := list.Length
    return !n ? S["Quest"] : Short(list[1]) (n > 1 ? ", then " Short(list[2]) : "") (n > 2 ? ", +" n - 2 : "")
}
; What Start is going to do, in plain words
QuestFoot() {
    if (QTab.note != "")
        return QTab.note
    does := Running ? "Doing " : "Start does "
    return NoQuest() ? (Running ? "Farming " Stat.field : "Nothing selected. Start farms " S["Field"]) : S["Quest"] = ALL_QUESTS ? does "all your quests" : does PicksText()
}
