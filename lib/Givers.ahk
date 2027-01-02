; Quest givers: when a quest says "Complete! Talk to ...", walk there from the hive, claim it, take the
; next one and go on. Routes and the way through the talk window come from Natro Macro (GPL-3.0; path
; authors: noobyguy, dully176 and the Natro Team). Only givers with a Natro route are visited.
;
; Steps are the same as in Map.ahk. "up wasd" lets go of everything, for jumps and waits on the spot.
; walk = on foot from the ramp, fly = from the red cannon, land = the steps after landing, last = the end of both.
; bees = what the wiki says you need for that area. hour = has a new quest only an hour after the last one.
global GIVERS := Map(
    "Black Bear", {bees: 0, hour: true, walk: ["s 10", "d 13.5", "w 6", "s 6"]},
    "Brown Bear", {bees: 0, hour: true, walk: ["sa 44.75", "a 42.5", "s 8.5", "a 22.5", "turn -2", "w 40", "s 1.2", "d 15"]
        , fly: ["fire", "down wa", "wait 1500", "glide", "wait 8000", "up wa"], land: ["d 20", "a 8", "sd 3", "s 2"]},
    "Polar Bear", {bees: 15, walk: ["sa 67.5", "turn 4", "w 31.5", "a 9", "s 9", "a 58.5", "w 49.5", "a 3.375", "w 36", "d 60", "s 60", "a 9", "w 9"]
        , fly: ["turn -4", "wait 100", "fire", "down w", "wait 800", "up w", "glide", "wait 2100", "drop", "wait 1000"], land: ["sa 7", "wa 9", "w 5"]
        , last: ["s 5", "d 2"]},
    ; the second "down w" keeps running, but in the new direction after the turn
    "Honey Bee", {bees: 15, walk: ["sa 67.5", "turn 4", "w 31.5", "a 9", "s 9", "a 58.5", "w 49.5", "sa 2.25", "a 36", "up wasd", "turn -2", "down w"
            , "jump 300", "wait 500", "turn 2", "down w", "wait 1000", "jump 300", "go 6", "up w", "d 6", "w 7", "a 6", "d 3", "w 32", "s 8.5"]
        , fly: ["fire", "down ds", "wait 1150", "glide", "wait 4050", "up s", "wait 1000", "up d", "wait 2200", "turn 4"], land: ["a 14", "w 4", "s 3", "d 11"]},
    "Bucko Bee", {bees: 0, walk: ["sa 88.875", "a 27", "turn -2", "w 50"]
        , fly: ["fire", "down a", "wait 700", "glide", "wait 4450", "up a", "drop", "wait 1000", "turn -2"], land: ["sa 4", "wa 8", "w 6", "s 5", "d 8", "w 30"]
        , last: ["up wasd", "jump 100", "w 6", "d 5", "sd 9", "d 4", "a 2", "s 28", "w 1.75", "a 9.5", "w 6.5", "up wasd", "wait 100", "jump 300", "w 5"]},
    "Riley Bee", {bees: 0, glider: true, walk: ["up wasd", "jump 100", "d 2", "wd 1.8", "d 32", "up wasd", "jump 300", "d 2", "wd 6", "d 3", "up wasd", "turn 2", "wait 100"
        , "down w", "jump 300", "up w", "w 2", "up wasd", "wait 1000", "down d", "jump 100", "wait 100", "jump 100", "wait 100", "drop", "up d", "wait 1100"
        , "d 20", "w 2", "wd 12", "w 10", "s 6", "up wasd", "turn 2", "wait 100", "w 5", "up wasd", "wait 100", "jump 300", "w 6", "up wasd", "wait 300"]}
)
; Others who say "Talk to me" in the list. Here so their names never get mistaken for one above.
global OTHER_GIVERS := ["Mother Bear", "Panda Bear", "Science Bear", "Dapper Bear", "Spirit Bear", "Sun Bear", "Gummy Bear", "Robo Bear", "Bee Bear"
    , "Stick Bug", "Onett", "Bubble Bee Man", "Ant Queen", "Diamond Mask"]
; Only Black Bear's quests come without a name in front. The list is from the wiki and Natro.
global BLACK_QUESTS := ["Sunflower Start", "Dandelion Deed", "Pollen Fetcher", "Red Request", "Into The Blue", "Variety Fetcher", "Bamboo Boogie", "Cobweb Sweeper"
    , "Leisure Loot", "White Pollen Wrangler", "Pineapple Picking", "Weed Wacker", "Red + Blue = Gold", "Colorless Collection", "Spirit of Springtime", "Lucky Landscaping"
    , "Azure Adventure", "Pink Pineapples", "Blue Mushrooms", "Rojo-A-Go-Go", "Pumpkin Plower", "Bouncing Around Biomes", "Blue Pineapples", "Rose Request"
    , "Search For The White Clover", "Stomping Grounds", "Collecting Cliffside", "Mountain Meandering", "Quest Of Legends", "High Altitude", "Blissfully Blue"
    , "Rouge Round-up", "White As Snow", "Solo On The Stump", "Colorful Craving", "Pumpkins, Please!", "Smorgasbord", "White Clover Redux", "Strawberry Field Forever"
    , "Tasting The Sky", "Whispy and Crispy", "Walk Through The Woods", "Get Red-y", "One Stop On The Tip Top", "Pretty Pumpkins", "Bee A Star"
    , "Bamboo Boogie 2: Bamboo Boogaloo", "Rocky Red Mountain", "Can't Without Ants", "The 15 Bee Zone", "Bubble Trouble", "Sweet And Sour", "Rare Red Clover", "Low Tier Treck"
    , "Okey-Pokey", "Capsaicin Collector", "Mountain Mix", "You Blue It", "Getting Stumped", "All-Whitey Then", "Red Delicacy", "Boss Battles", "Myth In The Making"
    , "Just White", "Just Red", "Just Blue", "A Bit Of Both", "Any Pollen", "The Whole Lot", "Between The Bamboo", "Play In The Pumpkins", "Plundering Pineapples"
    , "Stroll In The Strawberries", "Mid-Level Mission", "Blue Flower Bliss", "Delve Into Dandelions", "Fun In The Sunflowers", "Mission For Mushrooms", "Leisurely Lowlands"
    , "Triple Trek", "Pepper Patrol"]
global ClaimFails := Map(), ClaimTold := Map()      ; by quest title

; ---------------------------------------------------------------- who gave this quest?
; The game says it itself: "Complete! Talk to Polar Bear". The title is only used if that name can't be
; read. If the two disagree, or neither is clear, this returns "" and the quest is left to you.
GiverOf(q) {
    said := q.HasProp("talk") ? NameIn(RegExReplace(q.talk, "i)^.*?\bt[ao0][l1i|]k\s+t[o0]\b")) : ""
    from := TitleGiver(q.title)
    return said != "" && from != "" && said != from ? "" : said != "" ? said : from
}
; The giver a text names. It has to be nearly right, and clearly closer than any other name.
NameIn(text) {
    best := "", off := 99, second := 99
    for name in GiverNames() {
        n := Near(text, name)
        if (n < off)
            second := off, best := name, off := n
        else
            second := Min(second, n)
    }
    return best != "" && off <= Min(2, StrLen(best) // 4) && second - off >= 2 ? best : ""   ; "One Stop" is not Onett
}
GiverNames() {
    static names := 0
    if !names {
        names := OTHER_GIVERS.Clone()
        for name in GIVERS
            names.Push(name)
    }
    return names
}
; "Polar Bear: Teriyaki Jerky", "Honey Bee's Honey Hunt": the name is in front. Otherwise the whole title
; has to be one of Black Bear's, give or take a misread letter and a number at the end.
TitleGiver(title) {
    if (q := BookQuest(title))           ; QuestBook.ahk knows who gives which quest
        return q.who
    if ((name := NameIn(SubStr(title, 1, 14))) != "")
        return name
    bare := RegExReplace(Trim(title), "\s+\d$")
    for known in BLACK_QUESTS
        if (Abs(StrLen(bare) - StrLen(known)) <= 1 && Near(bare, known) <= (StrLen(known) > 9 ? 2 : 1))
            return "Black Bear"
    return ""
}

; ---------------------------------------------------------------- choosing
; Why we can't claim this finished quest, "wait" if it's only too early, or "" if we can.
ClaimProblem(q) {
    name := GiverOf(q)
    if (name = "")
        return "I can't tell for sure who gave you this one"
    if !GIVERS.Has(name)
        return "I don't know the way to " name
    g := GIVERS[name]
    if (g.bees > MaxBees())
        return name " is in the " g.bees " bee area, and I'm not sure you have that many bees"
    if (g.HasProp("glider") && S["Glider"] = "None")
        return "getting to " name " takes a Glider or Parachute"
    if (ClaimFails.Has(q.title) && ClaimFails[q.title] >= 2)
        return "I tried twice and it didn't work"
    if (g.HasProp("hour") && SinceClaim(name) < 61)
        return "wait"
    return ""
}
; The first finished quest we can claim, or 0.
CanClaim(list) {
    if !Extras()
        return 0
    if !Integer(IniRead(INI, "Quests", "claim", 1))
        return 0
    for q in list
        if (q.complete && ClaimProblem(q) = "")
            return q
    return 0
}
SinceClaim(name) {                      ; minutes since we last took a quest from them
    last := IniRead(INI, "Givers", name, "")
    try return DateDiff(A_NowUTC, last, "Minutes")
    return 9999
}

; ---------------------------------------------------------------- claiming
; Called at the hive before every trip in quest mode. Claims everything it can.
ClaimQuests() {
    global Quest, AtHome
    loop 6 {
        list := WholeList()
        for q in list                   ; say once which ones are yours to claim
            if (q.complete && (why := ClaimProblem(q)) != "" && why != "wait" && !ClaimTold.Has(q.title))
                ClaimTold[q.title] := true, Tell(q.title " is done! Please claim it yourself: " why ".")
        if !(q := CanClaim(list))
            break
        Wait(300)
        if ((again := FindSame(ReadQuests(), q.title)) && !again.complete)
            break                       ; misread, the next trip looks again
        if (PollenPct() != 0 && !Convert())
            break
        bag := PollenPct()              ; only with an empty bag, because the way back is a reset
        if (bag < 0 || bag >= 1 || !AtHive())
            break
        name := GiverOf(q), tries := ClaimFails.Has(q.title) ? ClaimFails[q.title] : 0
        Status("Claiming " q.title)
        result := Visit(name, tries)
        AtHome := false, lost := 0
        try GoHome()
        catch StopRun as e
            lost := e
        if (Running && DialogY() >= 0)  ; still talking: never touch it with the mouse, it could be a choice
            throw StopRun(name " is asking something that could cost items. I stopped so you can choose")
        if lost
            throw lost
        after := AfterVisit(list, q)
        if after {
            Log("Claimed " q.title " from " name), Tell("Claimed " q.title "!")
            IniWrite A_NowUTC, INI, "Givers", name
            if ClaimFails.Has(q.title)
                ClaimFails.Delete(q.title)
            NextQuest(list, after, q)
            if !Quest.on
                return
            continue
        }
        ClaimFails[q.title] := result = "choice" ? 2 : tries + 1
        Snapshot("claim-failed"), Log("Couldn't claim " q.title " from " name " (" result "), try " ClaimFails[q.title])
        if (result = "choice")
            ClaimTold[q.title] := true, Tell(name " asked something that could cost items, so I left. Please claim " q.title " yourself.")
    }
    GetQuest()
    if (!Quest.tasks.Length && Quest.field = "")
        EndQuests(ChosenOnly() && !Quest.order.Length ? "All the quests you selected are done!" : "Nothing left that I can do by myself in your quests.")
}
; Bears that never run out of quests: Polar Bear right away, Brown and Black Bear once an hour. Who has nothing for us in the list right now?
global ENDLESS := ["Polar Bear", "Brown Bear", "Black Bear"]
NeedsQuest() {
    if (!Extras() || !Quest.all || ChosenOnly() || !QTab.list.Length)
        return ""
    for name in ENDLESS {
        g := GIVERS[name], has := false
        for q in QTab.list
            has := has || BEARS[q.who].name = name || GiverOf(q) = name
        last := IniRead(INI, "Asked", name, ""), ago := 9999
        try ago := DateDiff(A_NowUTC, last, "Minutes")
        if (!has && g.bees <= MaxBees() && ago >= 60 && (!g.HasProp("hour") || SinceClaim(name) >= 61))
            return name
    }
    return ""
}
GetQuest() {
    if ((name := NeedsQuest()) = "")
        return
    if (PollenPct() != 0 && !Convert())
        return
    bag := PollenPct()                  ; only with an empty bag, because the way back is a reset
    if (bag < 0 || bag >= 1 || !AtHive())
        return
    Status("Getting a quest from " name), IniWrite(A_NowUTC, INI, "Asked", name), before := QTab.list.Length
    lost := 0
    global AtHome := false
    result := Visit(name, 0)
    try GoHome()
    catch StopRun as e
        lost := e
    if (Running && DialogY() >= 0)
        throw StopRun(name " is asking something that could cost items. I stopped so you can choose")
    if lost
        throw lost
    list := ScanQuests()
    Log("Asked " name " for a quest (" result "): " before " quests before, " list.Length " now")
    if (list.Length > before)
        IniWrite A_NowUTC, INI, "Givers", name
    if list.Length {
        for q in list
            q.every := q.tasks, q.bars := false
        now := QuestNow(list), Quest.tasks := Left(now.tasks), Quest.field := "", PickJob()
    }
}
; The same quest in another look at the list. Titles can come out a letter or two different.
FindSame(list, title) {
    for q in list
        if (!OtherNumber(q.title, title) && Abs(StrLen(q.title) - StrLen(title)) <= 2 && Near(q.title, title) <= Max(1, StrLen(title) // 9))
            return q
    return 0
}
; Reads the list again to see if the claim worked: the quest is gone, or it started over with new tasks.
; Has to look the same twice. Returns the new list, or 0.
AfterVisit(before, q) {
    loop 3 {
        list := WholeList(0)
        if !HasTasks(list)
            continue
        now := FindSame(list, q.title)
        if (!now || !now.complete)
            return list
    }
    return 0
}
; What to work on after a claim.
NextQuest(before, list, claimed) {
    global Quest
    LogQuests(list)
    if ChosenOnly() {                   ; handed in, so off your selection
        i := Quest.order.Length
        while (i > 0)
            FindSame([claimed], Quest.order[i]) && Quest.order.RemoveAt(i), i--
        S["Quest"] := JoinPicks(Quest.order), SaveSettings()
    }
    if Quest.all {
        now := QuestNow(list), Quest.tasks := now.tasks, Quest.field := ""
        PickJob()
        return
    }
    if !FindSame([claimed], Quest.title)        ; it was another quest, so yours just goes on
        return
    pick := 0, fresh := 0
    for q in list {
        old := FindSame(before, q.title)
        if ((!old || old.complete) && !q.complete && q.tasks.Length)
            fresh := q                  ; the one we just got
        if (S["Quest"] = "Fastest one" && CanDo(q) && (!pick || Minutes(q) < Minutes(pick)))
            pick := q
    }
    if (!pick && fresh && CanDo(fresh))
        pick := fresh
    if pick {
        Quest.title := pick.title, Quest.tasks := pick.tasks, Quest.field := "", Quest.line := "", Quest.gone := 0
        if (S["Quest"] != "Fastest one")
            S["Quest"] := pick.title
        Log("Next quest: " pick.title)
        if PickJob()
            return
    }
    EndQuests("Claimed " claimed.title "! " (fresh ? "The next one, " fresh.title ", needs you." : "There's no next one that I can do yet."))
}
EndQuests(msg) {                        ; with a honey goal it keeps farming, otherwise that was it
    if (S["Goal"] != HoneyGoal)
        throw StopRun(msg)
    Quest.on := false, Tell(msg " I'm still farming honey.")
}

; ---------------------------------------------------------------- going there and talking
; Returns "talked", "no prompt", "choice" or "no cannon". The first try flies if you have the Glider, the second walks.
Visit(name, tries) {
    g := GIVERS[name], fly := !tries && g.HasProp("fly") && S["Travel"] = "Smart" && S["Glider"] = "Glider"
    CheckSpeed(), LetGo()
    GoToRamp()
    if fly {
        if !GetInCannon()
            return "no cannon"
        Status("Flying to " name)
        RunSteps(g.fly), RunSteps(g.land)       ; apart, because waits in a flight count from the launch
    } else {
        Status("Going to " name)
        RunSteps(g.walk)
    }
    if g.HasProp("last")
        RunSteps(g.last)
    FinishTurn(), Steer("")
    result := "no prompt"
    loop 2 {                            ; the first talk hands the quest in, the second takes the next one
        Wait(500)
        if !SeesGiver(name)
            break
        Status("Talking to " name)
        Tap("e", 100), Wait(2000)
        if ((result := TalkThrough()) != "talked")
            break
    }
    PointAt(350, offsetY + 100)
    return result
}
; Is the blue E prompt here, and is it about talking to them? E on any other prompt could open or use something.
SeesGiver(name) {
    if (!SeesPrompt("e_button") && PromptBlue() < 20)
        return false
    for mode in [0, 100] {
        bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 40 "|420|75"), text := ""
        try for line in OcrLines(bmp, mode)
            text .= line.text " "
        Gdip_DisposeImage(bmp)
        if (Near(text, "Talk to") <= 1 || Near(text, name) <= 2)
            return true
    }
    Snapshot("not-a-giver"), Log("There's a prompt, but not to talk to " name ": " text)
    return false
}
; Clicks through the talk window. It reads the words before every click, and stops for anything that
; smells like a choice: during Beesmas the bears also offer to take one of your presents.
TalkThrough() {
    clicks := 0
    while (clicks < 80) {
        y := DialogY()
        if (y < 0) {
            Wait(300)
            if (DialogY() < 0)          ; really closed
                return clicks ? "talked" : "no talk window"
            continue
        }
        text := DialogText(y)
        if (text = "" || Risky_Words(text)) {
            Snapshot("talk-choice"), Log("Not clicking this: " (text = "" ? "(can't read it)" : text))
            return "choice"
        }
        if (DialogY() != y)             ; it changed while we were reading
            continue
        PointAt(windowWidth // 2, y - 15), Wait(30)
        Click
        clicks++, Wait(150)
    }
    return "choice"
}
Risky_Words(text) {
    return Near(text, "present") <= 1 || Near(text, "purchase") <= 1 || Near(text, "donate") <= 1
        || RegExMatch(text, "i)\b(gifts?|buy|pay|spend|costs?|sell|trade|exchange|skip|abandon)\b") > 0
}
DialogText(edge) {                      ; "" if nothing inside the window (above its bottom edge) can be read
    for mode in [0, 100] {
        top := windowHeight * 45 // 100, text := "", inside := ""
        bmp := Grab(windowX + windowWidth // 2 - 350 "|" windowY + top "|700|" windowHeight - top)
        try for line in OcrLines(bmp, mode)
            text .= line.text " ", inside .= top + line.y < edge ? line.text : ""
        Gdip_DisposeImage(bmp)
        if (StrLen(RegExReplace(inside, "[^A-Za-z]")) >= 2)
            return text
    }
    return ""
}
; The bottom edge of the blue talk window, dark blue above light blue. Returns its height on screen, or -1.
DialogY() {
    static pic := 0
    if !pic {                           ; the same picture Natro looks for
        pic := Gdip_CreateBitmap(20, 20), gfx := Gdip_GraphicsFromImage(pic)
        Gdip_GraphicsClear(gfx, 0xFF3283FF), brush1 := Gdip_BrushCreateSolid(0xFF2257A8)
        Gdip_FillRectangle(gfx, brush1, 0, 0, 20, 10)
        Gdip_DeleteBrush(brush1), Gdip_DeleteGraphics(gfx)
    }
    UpdateWindow()
    top := 2 * windowHeight // 3, h2 := windowHeight // 3, y := -1
    bmp := Grab(windowX + windowWidth // 2 - 50 "|" windowY + top "|100|" h2)
    if (Gdip_ImageSearch(bmp, pic, &pos, , , , , 10, , 3) = 1)
        y := Integer(StrSplit(pos, ",")[2])
    else if (UiSize != 1)               ; resized pictures are soft right at the edge, so skip that row
        loop h2 - 20 {
            at := A_Index - 1
            if (EdgeAt(bmp, at, 10) && EdgeAt(bmp, at, 50) && EdgeAt(bmp, at, 90)) {
                y := at
                break
            }
        }
    Gdip_DisposeImage(bmp)
    return y < 0 ? -1 : top + y
}
EdgeAt(bmp, y, x) {
    for dy in [2, 5, 8, 11, 14, 17]
        if (Diff(Gdip_GetPixel(bmp, x, y + dy) & 0xFFFFFF, dy < 10 ? 0x2257A8 : 0x3283FF) > 12)
            return false
    return true
}
