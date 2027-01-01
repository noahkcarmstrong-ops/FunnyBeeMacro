; The Quests tab: everybody who gives quests on the left, what they want on the right. Click a quest and that's what it works on.
; The little heads are drawn by this script, a plain cartoon bear or bee in everyone's color. They aren't copies of the game's art.
global BEARS := [{name: "Black Bear", fur: 0x3B3A40}, {name: "Brown Bear", fur: 0x9A6237}, {name: "Mother Bear", fur: 0xD9A066}, {name: "Panda Bear", fur: 0xF3F3F1, ears: 0x2A2A2E}
    , {name: "Science Bear", fur: 0x8C97A8}, {name: "Polar Bear", fur: 0xE8F4FB}, {name: "Spirit Bear", fur: 0x9AE0D2}, {name: "Honey Bee", fur: 0xFFC93A, bee: true}
    , {name: "Bucko Bee", fur: 0x4C93F0, bee: true}, {name: "Riley Bee", fur: 0xF0564C, bee: true}, {name: "Others", fur: 0xB9A4E8, other: true}]
global QTAB_H := 372
global QTab := {who: 1, list: [], read: false, note: "", bears: [], cards: [], chips: [], page: 0, at: ""}

BuildQuestTab() {
    for b in BEARS
        btn := AddBtn("", 0, 0, PickBear.Bind(A_Index), "bear"), btn.tab := "Quests", btn.n := A_Index, QTab.bears.Push(btn)
    loop 5
        btn := AddBtn("", 0, 0, PickCard.Bind(A_Index), "card"), btn.tab := "Quests", btn.n := A_Index, QTab.cards.Push(btn)
    for c in [["Off", "Off"], ["All of them", ALL_QUESTS], ["Fastest one", "Fastest one"]]
        btn := AddBtn(c[1], 0, 0, PickQuest.Bind(c[2]), "chip"), btn.tab := "Quests", btn.pick := c[2], QTab.chips.Push(btn)
    QTab.read := AddBtn("Read my quests", 0, 0, LoadQuests, "chip"), QTab.read.tab := "Quests"
    QTab.fetch := AddBtn("", 0, 0, () => (SlideTo("Extras", S["Extras"] = "On" ? "Off" : "On")), "chip"), QTab.fetch.tab := "Quests"
}
PickBear(n) => (QTab.page := QTab.who = n && QuestsOf(n).Length > (QTab.page + 1) * 5 ? QTab.page + 1 : 0, QTab.who := n, Wake())
PickQuest(title) {
    S["Quest"] := title
    if (!NoQuest() && S["Goal"] != GOALS[1])
        S["Goal"] := GOALS[1], GoalSwitched()
    SetTimer(SaveSettings, -700), ShowRows()
}
PickCard(n) {
    list := QuestsOf(QTab.who), n += QTab.page * 5
    if (n <= list.Length)
        PickQuest(S["Quest"] = list[n].title ? "Off" : list[n].title)       ; clicking it again lets go of it
}
; Who a quest comes from. Only Black Bear's have no name in front
BearOf(title) {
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
QuestsOf(n) {
    out := []
    for q in QTab.list
        if (q.who = n)
            out.Push(q)
    return out
}
; Reads your whole quest list: opens it, goes to the top, and scrolls down until nothing new comes. Only when you ask, because it needs the mouse
LoadQuests() {
    static busy := false
    if Running
        return (QTab.note := "It's working right now.|Press Stop first", Wake())
    if busy
        return
    if !UpdateWindow()
        return (QTab.note := "Open Roblox first", Wake())
    busy := true, QTab.note := "Reading your quests.|Hands off for a few seconds", Wake()
    try {
        WinActivate(S["Target"]), WinWaitActive(S["Target"], , 2)
        FindOffset(), Sleep(150)
        loop 2                          ; open it, and look whether it really opened
            if !QuestsOpen()
                PointAt(84, offsetY + 120), Sleep(60), Click(), Sleep(1000)
        PointAt(150, windowHeight // 2)
        loop 8
            Click("WheelUp 5"), Sleep(25)
        Sleep 250
        all := [], before := "", same := 0
        loop 25 {
            UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), page := ReadBoxes(bmp), text := ""
            for q in page {
                text .= q.title q.tasks.Length "|"
                q.face := FaceOf(bmp, q.y + 10)
                if (q.tasks.Length || q.complete)
                    AddQuest(all, q)
            }
            Gdip_DisposeImage(bmp)
            same := text = before ? same + 1 : 0, before := text
            if (same >= 2)
                break
            QTab.note := "Reading your quests.|" all.Length " found so far", Wake()
            PointAt(150, windowHeight // 2), Click("WheelDown 1"), Sleep(170)
        }
        loop 8
            Click("WheelUp 5"), Sleep(20)
        PointAt(350, offsetY + 100)
        if all.Length {
            LogQuests(all), KnowFaces(all), QTab.list := []
            for q in all
                QTab.list.Push(QuestCard(q))
            QTab.note := "", QTab.at := A_Now, QTab.page := 0
            if !QuestsOf(QTab.who).Length       ; show somebody who does want something
                QTab.who := QTab.list[1].who
        } else
            QTab.note := "I can't read your quests.|Open the list yourself|(the ? button) and try again"
    } catch Error as e
        LogError(e), QTab.note := "That didn't work, try again"
    finally
        busy := false
    Wake()
}
QuestsOpen() {                          ; the quest boxes are there or they aren't, no reading needed
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), n := ReadBoxes(bmp, false).Length, Gdip_DisposeImage(bmp)
    return n > 0
}
; Some quests don't say who they're from, but they have the same face in front as one that does
KnowFaces(all) {
    DirCreate "pictures\from your game"
    for q in all
        q.who := BearOf(q.title), q.look := FaceColors(q.face), q.named := InStr(q.title, BEARS[q.who].name)
    for q in all {
        if !q.named
            for other in all
                if (other.named && SameFace(q.look, other.look) < 14) {
                    q.who := other.who
                    break
                }
        file := "pictures\from your game\" BEARS[q.who].name ".png"
        if (q.named && !FileExist(file))
            Gdip_SaveBitmapToFile(q.face, file)
    }
    for q in all
        Gdip_DisposeImage(q.face), q.face := 0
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
QuestCard(q) {
    done := 0, sum := 0
    for t in q.tasks
        done += t.pct >= 100, sum += Min(100, t.pct)
    can := q.complete || CanDo(q)
    return {title: q.title, who: q.HasProp("who") ? q.who : BearOf(q.title), done: q.complete ? q.tasks.Length : done, all: q.tasks.Length, complete: q.complete, can: can
        , pct: q.complete ? 100 : q.tasks.Length ? sum / q.tasks.Length : 0, left: can && !q.complete ? Minutes(q) : -1}
}
; The quest it's working on right now moves along while it runs
LiveCard(q) {
    if (!Quest.on || Quest.all || Near(Quest.title, q.title) > 2)
        return q
    sum := 0
    for t in Quest.tasks
        sum += t.HasProp("pct") ? (t.need > 0 ? Min(100, t.have * 100 / t.need) : Min(100, t.pct)) : 0
    if Quest.tasks.Length
        q.pct := Max(q.pct, sum / Max(q.all, Quest.tasks.Length) + (q.all > Quest.tasks.Length ? 100 * (q.all - Quest.tasks.Length) / q.all : 0))
    if (Quest.done)
        q.pct := 100, q.complete := true
    q.left := Quest.eta >= 0 ? Quest.eta : q.left
    return q
}
TimeLeft(m) => m < 0 ? "" : m < 1 ? "under 1 min" : m < 60 ? "about " Round(m) " min" : m < 1440 ? "about " Round(m / 60, m < 600 ? 1 : 0) " h" : "about " Round(m / 1440, 1) " days"

; How often it really finished a quest from this one. Counted from real runs only, never guessed. Pressing Stop yourself doesn't count
global QTry := ""
CountQuest(title, good) {
    who := BEARS[BearOf(title)].name, p1 := StrSplit(IniRead(INI, "QuestRate", who, "0,0"), ",")
    IniWrite Integer(p1[1]) + good "," Integer(p1[2]) + 1, INI, "QuestRate", who
    Log("Quest " title ": " (good ? "finished" : "not finished") ". " who " " Integer(p1[1]) + good " of " Integer(p1[2]) + 1)
}
QuestRate(who) {
    static cache := Map(), at := Map()
    if (!at.Has(who) || A_TickCount - at[who] > 3000)
        at[who] := A_TickCount, cache[who] := IniRead(INI, "QuestRate", who, "0,0")
    p1 := StrSplit(cache[who], ",")
    return Integer(p1[2]) ? Round(100 * p1[1] / p1[2]) "% finished (" p1[1] " of " p1[2] ")" : "not tried yet"
}
Ago(at) => at = "" ? "" : (m := DateDiff(A_Now, at, "Minutes")) < 1 ? "just now" : m < 60 ? m " min ago" : Round(m / 60) " h ago"
QuestSig() {
    s1 := QTab.who " " S["Quest"] " " S["Extras"] " " QTab.note " " QTab.page " " QTab.list.Length " " Ago(QTab.at) " "
    for group in [QTab.bears, QTab.cards, QTab.chips, [QTab.read, QTab.fetch]]
        for b in group
            s1 .= Looks(b)
    for q in QTab.list
        s1 .= q.title Round(q.pct) Round(q.left)
    return s1
}
PaintQuests(gfx, y, open) {
    a := 255 * open ** 2
    if (open < 0.05)
        return
    for b in QTab.chips                 ; what it works on
        on := b.pick = S["Quest"], b.face := on ? 0x7BDD25 : 0xF7E98A, b.lip := on ? 0x4E9414 : 0xC9B43A, PaintBtn(gfx, b, [14, 76, 186][A_Index], y, [56, 104, 104][A_Index], 26, 11, a)
    RoundBox(gfx, 0xDDCB45, 12, y + 36, 122, 330, 14, 200 * a / 255)
    for b in QTab.bears {               ; everybody on the left
        w := BEARS[b.n], yy := y + 40 + (b.n - 1) * 29.3, on := QTab.who = b.n, n := QuestsOf(b.n).Length
        b.x := 14, b.y := yy, b.w := 118, b.h := 27
        if (on || b.hot.v > 0.01)
            RoundBox(gfx, on ? 0xFF9D14 : 0xFFF6B0, 15, yy, 116 + 1.5 * b.hot.v, 27, 10, (on ? 255 : 170 * b.hot.v) * a / 255)
        Head(gfx, 31 + 1.5 * b.hot.v, yy + 14, 9.5 + 0.9 * b.hot.v + 0.8 * b.wob.v, w, a)
        Write_(gfx, w.name, 45, yy, 80, 27, 11, 0x2B2206, a, 0)
        if n
            Gdip_FillEllipse(gfx, Brush(0xE8503C, a), 119, yy + 1, 13, 13), Write_(gfx, n, 119, yy + 1, 13, 13, 9, 0xFFFFFF, a)
    }
    who := BEARS[QTab.who], list := QuestsOf(QTab.who)
    Head(gfx, 158, y + 55, 15, who, a)
    Write_(gfx, who.name, 180, y + 38, 164, 20, 16, 0x1F2A30, a, 0)
    Write_(gfx, QuestRate(who.name), 180, y + 56, 164, 15, 11, 0x7A6B12, a, 0)
    for b in QTab.cards {
        if (b.n + QTab.page * 5 > list.Length) {
            b.w := 0
            continue
        }
        q := LiveCard(list[b.n + QTab.page * 5]), yy := y + 80 + (b.n - 1) * 46 - 1.5 * b.hot.v + 2.5 * b.press.v, on := S["Quest"] = q.title
        b.x := 142, b.y := yy, b.w := 204, b.h := 42
        RoundBox(gfx, 0x5A4306, 143, yy + 3, 202, 43, 11, 50 * a / 255)
        RoundBox(gfx, on ? 0xD9FF9E : Mix(0xFFF9CF, 0xFFFFFF, b.hot.v), 142, yy, 204, 43, 11, a)
        name := who.HasProp("other") ? q.title : Trim(RegExReplace(q.title, "i)^" who.name "('s)?[\s:.]*"))
        keep := Clip(gfx, 146, yy, 194, 41)
        Write_(gfx, name = "" ? q.title : name, 151, yy + 1, 190, 20, 13, 0x1F2A30, a, 0)
        Unclip(gfx, keep)
        RoundBox(gfx, 0xD8C98A, 151, yy + 22, 150, 7, 4, a), RoundBox(gfx, q.complete ? 0x58B81A : 0xFF9D14, 151, yy + 22, Max(7, 1.5 * q.pct), 7, 4, a)
        Write_(gfx, Floor(q.pct) "%", 302, yy + 17, 42, 16, 12, 0x1F2A30, a)
        Write_(gfx, (on ? "Picked  -  " : "") (q.complete ? "done, go claim it" : q.can ? TimeLeft(q.left) : "I can't do all of this yet"), 151, yy + 28, 190, 14, 10, on ? 0x3F7A0D : 0x7A6B12, a, 0)
    }
    if !list.Length
        loop parse QTab.note != "" ? QTab.note : QTab.list.Length ? "Nothing from this one|in your quest list" : "Open your quest list in the|game (the ? button), then|click Read my quests", "|"
            Write_(gfx, A_LoopField, 142, y + 100 + A_Index * 18, 204, 18, 12, 0x7A6B12, a)
    else
        Write_(gfx, QTab.note != "" ? StrSplit(QTab.note, "|")[1] : list.Length > 5 ? "Click " who.name " again for more" : QTab.at != "" ? "Read " Ago(QTab.at) : "", 142, y + 312, 204, 16, 11, 0x7A6B12, a)
    on := S["Extras"] = "On", QTab.fetch.text := on ? "Hand in: On" : "Hand in: Off"
    QTab.fetch.face := on ? 0x7BDD25 : 0xF7E98A, QTab.fetch.lip := on ? 0x4E9414 : 0xC9B43A
    PaintBtn(gfx, QTab.read, 142, y + 333, 114, 27, 11, a), PaintBtn(gfx, QTab.fetch, 262, y + 333, 84, 27, 11, a)
}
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
    for q in QTab.list
        if (q.title = S["Quest"])
            return (q := LiveCard(q), Short(q.title) ": " Floor(q.pct) "%" (q.left >= 0 ? ", " TimeLeft(q.left) " left" : ""))
    return "It picks the best fields for your quests"
}
