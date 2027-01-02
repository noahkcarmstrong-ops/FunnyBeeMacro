; Reads the quest list box by box. Every quest is a light bar with its name, and under it a bar for every task that fills up green.
; The boxes say exactly what belongs together and the green says exactly how far it is, so a misread number can't ruin it.
QuestKind(c) {
    r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
    return g > 140 && g > r + 35 && g > b + 45 ? "g" : r > 95 && r > g * 1.45 && r > b * 1.7 ? "r" : Min(r, g, b) > 95 && Max(r, g, b) - Min(r, g, b) < 75 ? "t" : "."
}
; bmp: the game window. Returns [{title, tasks: [{text, pct, ...}], complete, y}]
ReadBoxes(bmp, words := true) {
    Gdip_LockBits(bmp, 0, 0, Min(windowWidth, 420), windowHeight, &stride, &scan0, &data)
    Px := (x, y) => QuestKind(NumGet(scan0 + y * stride + x * 4, "uint"))
    runs := [], cur := "", from := 0, top := offsetY + 150, low := Min(windowHeight - 60, offsetY + 860)
    loop low - top {
        y := top + A_Index - 1, right := left := 0
        for x in [249, 251, 253]
            right += Px(x, y) = "t"
        for x in [8, 10, 11]
            left += (k := Px(x, y)) = "g" || k = "r"
        k := right >= 2 ? "t" : left >= 2 ? "b" : "."
        if (k != cur) {
            if (cur ~= "^[tb]$" && y - from >= 12)
                runs.Push({k: cur, a: from, b: y - 1})
            cur := k, from := y
        }
    }
    for r in runs
        if (r.k = "b") {
            most := 0
            for y in [r.a + 2, r.b - 2] {
                far := 5
                loop 250
                    if (Px(5 + A_Index, y) = "g")
                        far := 5 + A_Index
                most := Max(most, (far - 5) / 2.5)
            }
            r.pct := most >= 99.4 ? 100 : most > 0 ? Min(99.9, most + 0.4) : 0
        }
    Gdip_UnlockBits(bmp, &data)
    out := []
    for i, r in runs {
        if (r.k = "b" && out.Length && r.a - last <= 8) {
            last := r.b, q := out[out.Length]
            if words
                q.tasks.Push(ReadBar(bmp, r))
            else
                q.tasks.Push({text: "", pct: r.pct, a: r.a, b: r.b})
        } else if (r.k = "t" && i < runs.Length && runs[i + 1].k = "b" && runs[i + 1].a - r.b <= 8)
            last := r.b, out.Push({title: words ? ReadName(bmp, r.b) : "", y: (r.b - 10), tasks: [], complete: false, face: 0})
    }
    return FinishedOnes(out)
}
FinishedOnes(out) {
    for q in out {                      ; "Complete! Talk to Black Bear" is a bar too, a full one
        for t in q.tasks
            if (t.HasProp("raw") && Near(t.raw, "Complete! Talk to") <= 4)
                q.complete := true, q.talk := t.raw
        if q.complete
            q.tasks := []
    }
    return out
}
CutText(bmp, x, y, w, h, mode) {
    big := Gdip_CreateBitmap(w * 3 + 40, h * 3 + 40), gfx := Gdip_GraphicsFromImage(big)
    Gdip_SetInterpolationMode(gfx, 7), Gdip_GraphicsClear(gfx, 0xFFA04836)
    Gdip_DrawImage(gfx, bmp, 20, 20, w * 3, h * 3, x, y, w, h), Gdip_DeleteGraphics(gfx), text := ""
    try for line in OcrLines(big, mode)
        text .= (text = "" ? "" : " ") line.text
    Gdip_DisposeImage(big)
    return Trim(text)
}
ReadName(bmp, bottom) {
    best := ""
    for mode in [0, 85, 120] {
        text := RegExReplace(CutText(bmp, 27, bottom - 20, 208, 22, mode), "\s+[xX×*:]\s*$")
        if (StrLen(RegExReplace(text, "[^A-Za-z]")) > StrLen(RegExReplace(best, "[^A-Za-z]")))
            best := text
    }
    return CleanTitle(best)
}
; Reads a task a few times and keeps the one whose numbers fit the green bar
ReadBar(bmp, r, menu := false) {
    best := 0, off := 999, was := "?", sure := false, key := menu ? InkKey(bmp, 11, r.a + 1, 285, r.b - r.a - 1) : 0, have := menu && MenuSeen.Has(key)
    if (have && RegExMatch(MenuSeen[key], "([\d.,]*\d)\s*/\s*([\d.,]*\d)\D*$", &m) && (n := Digits(m[2])) && Abs(100 * Digits(m[1]) / n - r.pct) > 1.5)
        have := false                   ; what it remembers doesn't fit the bar anymore
    for mode in have ? [0] : menu ? [0, 120, 90, 150] : [0, 120, 90, 150] {       ; cleaned too: where the green ends went right through a word
        t := {text: have ? MenuSeen[key] : menu ? CleanText(bmp, 11, r.a + 1, 285, r.b - r.a - 1, mode) : CleanText(bmp, 6, r.a, 250, r.b - r.a + 1, mode)}
        if (StrLen(t.text) < 5)
            continue
        ReadTask(t), miss := (menu && r.HasProp("full") && r.full && Near(t.text, "Complete") <= 1 ? 0 : Abs(t.pct - r.pct)) + (t.kind = "" ? 25 : 0) + (t.need ? 0 : 20)
        if (miss < off)
            best := t, off := miss
        if (off < 1.5 || menu && (Plain(t.text) = was || t.kind = "" && t.HasProp("why") && t.need && miss < 26.5)) {      ; it fits, or it read the same twice
            sure := true
            break
        }
        was := Plain(t.text)
    }
    if (menu && sure)
        MenuSeen[key] := best.text
    if !best
        best := {text: "?", kind: "", have: 0, need: 0, pct: 0, fields: []}
    best.raw := best.text, best.a := r.a, best.b := r.b
    ; "...complete Round 10 or higher. 0/1": the number that counts is the one at the end, if it fits the bar
    if (RegExMatch(best.text, "([\d.,]*\d)\s*/\s*([\d.,]*\d)\D*$", &m) && (n := Digits(m[2])) && Abs(100 * Digits(m[1]) / n - r.pct) < 1.5)
        best.have := Digits(m[1]), best.need := n, best.pct := r.pct
    if (Abs(best.pct - r.pct) > 1.5 && best.need > 0)     ; the number was misread, the bar never is
        best.have := Round(best.need * r.pct / 100)
    best.pct := r.pct
    if (menu && r.HasProp("full") && r.full) {       ; done is when it says "Complete!", or when the numbers do. A bar at 99% looks just as full
        if (Near(best.text, "Complete") <= 1)
            best.pct := 100, best.have := best.need
        else if (RegExMatch(best.text, "([\d.,]*\d)\s*/\s*([\d.,]*\d)\D*$", &m) && (n := Digits(m[2])))
            best.pct := Digits(m[1]) >= n ? 100 : 99.9
    }
    return best
}
; The little face in front of a quest's name. Kept on this PC only, as the icon for whoever it is
FaceOf(bmp, bottom) => Gdip_CloneBitmapArea(bmp, 8, bottom - 18, 17, 17)
FaceColors(face) {
    out := []
    loop 64
        c := Gdip_GetPixel(face, 1 + Mod(A_Index - 1, 8) * 2, 1 + (A_Index - 1) // 8 * 2), out.Push(c >> 16 & 255, c >> 8 & 255, c & 255)
    return out
}
SameFace(a, b) {
    off := 0
    for i, v in a
        off += Abs(v - b[i])
    return off / a.Length
}
; ---- pictures. A file in the pictures folder always wins: "Black Bear.png", "Clover.png"... Else the face from your own quest list
Picture(name) {
    static cache := Map(), at := Map()
    if (cache.Has(name) && (cache[name] || A_TickCount - at[name] < 5000))
        return cache[name]
    at[name] := A_TickCount, cache[name] := 0
    for path in ["pictures\" name ".png", "pictures\" name ".jpg", "", "pictures\from your game\" name ".png"]
        if (path = "" && (bmp := PackedPicture(name)) > 0)
            return cache[name] := bmp
        else if FileExist(path) && (bmp := Gdip_CreateBitmapFromFile(path)) > 0
            return cache[name] := bmp
    return 0
}
; The zone pictures that come with the macro. All real, taken by the macro in the game
PackedPicture(name) {
    static pack := 0
    if !pack {
        pack := Map()
        try loop parse FileRead(A_ScriptDir "\lib\zonepics.txt"), "`n", "`r"
            if (cut := InStr(A_LoopField, "|"))
                pack[SubStr(A_LoopField, 1, cut - 1)] := SubStr(A_LoopField, cut + 1)
    }
    return pack.Has(name) ? Gdip_BitmapFromBase64(pack[name]) : 0
}
DrawPicture(gfx, bmp, x, y, w, h, a) {          ; fitted inside the box, never stretched
    Gdip_GetImageDimensions(bmp, &iw, &ih), k := Min(w / iw, h / ih)
    Gdip_SetInterpolationMode(gfx, 7), Gdip_DrawImage(gfx, bmp, x + (w - iw * k) / 2, y + (h - ih * k) / 2, iw * k, ih * k, 0, 0, iw, ih, a / 255)
}

; What you see of the quest list right now. Reading words takes long, so while the same boxes stand in the same spots only the green gets
; measured. tasks: what's left to do, every: all of them
ReadQuests(mode := "", bmp := 0) {
    static old := [], look := "", at := 0
    if (mode != "")
        return ReadWords(mode, bmp)
    own := !bmp
    if own
        UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    if BigMenu(bmp) {                   ; the quest menu is open and covers the small list. Read as the small one it says complete nonsense: that's how
        if own {                        ; it once called a quest done that it hadn't even started
            Gdip_DisposeImage(bmp), Log("The quest menu is open, closing it"), CloseQuests()
            bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
        }
        if BigMenu(bmp) {
            if own
                Gdip_DisposeImage(bmp)
            return []                   ; nothing to see, so what we knew still counts
        }
    }
    fresh := ReadBoxes(bmp, false), now := "", same := true
    for q in fresh {
        now .= q.y ":"
        for t in q.tasks
            now .= t.a "-" t.b " "
    }
    if (now != look || A_TickCount - at > 240000)
        same := false
    else for i, q in fresh              ; less green than before, or suddenly a lot more: that's another task
        for k, t in q.tasks
            if (old[i].boxes[k].pct > t.pct + 1.5 || old[i].boxes[k].pct < t.pct - 25)
                same := false
    if !fresh.Length {
        list := UiSize != 1 ? ReadWords("", bmp) : []
        for q in list
            KnownTasks(q), q.every := q.tasks
    } else if same {
        list := old
        for i, q in fresh
            for k, t in q.tasks {
                old[i].boxes[k].pct := t.pct
                if (k <= old[i].every.Length)
                    one := old[i].every[k], one.have := one.need > 1 && Abs(one.pct - t.pct) > 0.5 ? Round(one.need * t.pct / 100) : one.have, one.pct := t.pct
            }
    } else {
        list := ReadBoxes(bmp), look := now, at := A_TickCount, old := list
        for i, q in list
            KnownTasks(q), q.every := q.tasks, q.boxes := fresh[i].tasks, q.bars := false
        DirCreate "pictures\from your game"
        for q in list {                 ; the little face in front is the icon in the Quests tab. It stays on this PC
            file := "pictures\from your game\" (who := BEARS[BearOf(q.title)].name) ".png"
            if (InStr(q.title, who) && !FileExist(file))
                face := FaceOf(bmp, q.y + 10), Gdip_SaveBitmapToFile(face, file), Gdip_DisposeImage(face)
        }
    }
    if own
        Gdip_DisposeImage(bmp)
    out := []
    for q in list
        out.Push(Progress(q))
    Wake()
    return out
}
BigMenu(bmp) {
    for q in ReadMenu(bmp, false)
        if (q.tasks.Length || q.title != "")
            return true
    return false
}
; What a quest asks for comes from the quest menu. The small list on the side only says how far each of those tasks is, and it never decides that
; something is done: a full bar, a task that's gone from it or "Complete!" only means it's time to look in the menu
Progress(q) {
    known := FindSame(QTab.list, q.title)
    if !known                           ; never saw it in the menu
        return {title: q.title, y: q.y, tasks: Left(q.every), every: q.every, complete: false, bars: q.bars, hint: q.complete || !Left(q.every).Length, who: BearOf(q.title)}
    seen := Map(), hint := false
    for t in q.every {
        if !t.HasProp("mine")
            continue
        k := t.mine
        for now in known.tasks          ; the menu may have been read again since, so the same task is another object now
            if (now = k || now.need = k.need && TaskText(now) = TaskText(k))
                k := now
        seen[ObjPtr(k)] := true, k.away := 0
        if (k.pct >= 100)
            continue
        if (t.pct >= 100)
            Doubt(k)
        else if (t.pct > k.pct - 2)     ; it only goes up. A lot lower means it's not the same one
            k.pct := Max(k.pct, t.pct), k.have := k.need > 1 ? Max(k.have, Round(k.need * k.pct / 100)) : k.have
    }
    for k in known.tasks                ; only what isn't done is on the small list
        if (k.pct < 100 && !seen.Has(ObjPtr(k)) && (seen.Count || q.complete))
            Doubt(k)
    CountUp(known)
    todo := Left(known.tasks)
    return {title: known.title, y: q.y, tasks: todo, every: known.tasks, complete: known.complete, bars: false, hint: !known.complete && known.tasks.Length && !todo.Length, who: known.who}
}
; It looks like this task is finished. Three times in a row, over 4 seconds, and it goes off the list until the menu was read. When the menu said
; no before, it takes the menu's word and doesn't ask again every minute
; Did the last look at the small list say that a task of this quest might be done?
LooksDone() {
    for title in Quest.all ? [Quest.active] : [Quest.title]
        if (q := FindSame(QTab.list, title))
            for k in q.tasks
                if (k.pct < 100 && k.HasProp("away") && k.away && !(k.HasProp("sure") && A_TickCount - k.sure < 240000))
                    return true
    return false
}
Doubt(k) {
    if (k.HasProp("sure") && A_TickCount - k.sure < 240000)
        return
    if (!k.HasProp("away") || !k.away)
        k.away := 0, k.since := A_TickCount
    if (++k.away >= 3 && A_TickCount - k.since >= 4000 && !(k.HasProp("maybe") && k.maybe))
        k.maybe := true, Quest.check := true, Log("Reading the quest menu next, to see if this is complete: " TaskText(k))
}
; The small list on the side is harder to read than the quest menu. So what a task asks for comes from the menu, and only how far it is comes
; from here. It once read "Bamboo Field" as "BQoo" halfway a quest, believed that, and stopped at 21 of 30 million
KnownTasks(q) {
    known := FindSame(QTab.list, q.title), open := known ? Left(known.tasks) : []
    Bare := (t) => RegExReplace(StrLower(TaskText(t)), "[^a-z]")
    for i, t in q.tasks {
        best := 0, off := 9, next := 9, mine := Bare(t)
        for k in known ? known.tasks : [] {
            his := Bare(k), n := Letters(mine, his) / Max(1, StrLen(mine), StrLen(his)) - (k.need > 1 && k.need = t.need ? 0.5 : 0)
            if (n < off)
                next := off, off := n, best := k
            else
                next := Min(next, n)
        }
        if (best && off <= 0.3 && next - off >= 0.03) {
            if (best.kind != "" || t.kind = "")
                TakeTask(t, best)
        } else if (t.kind = "" && t.pct < 100 && open.Length = q.tasks.Length && open[i].kind != "")
            TakeTask(t, open[i])            ; not a word to recognize, but it's the same quest with just as many tasks left, so it's the one in that place
        BookTask(q, t)
    }
}
; The same task, so it asks for the same thing. How far it is stays what was just seen
TakeTask(t, k) {
    for prop in ["text", "kind", "fields", "color", "goo", "petals", "mob", "place", "why", "show"]
        if k.HasProp(prop)
            t.%prop% := k.%prop%
        else if t.HasProp(prop)
            t.DeleteProp(prop)
    t.mine := k
    if (k.need > 1)
        t.need := k.need, t.have := Round(k.need * t.pct / 100)
}
; Can't read where it is? Then what this quest can ask for says it
BookTask(q, t) {
    if (t.pct >= 100 || t.fields.Length || t.HasProp("color") || t.HasProp("petals") || t.HasProp("goo") || t.kind != "" && t.kind != "pollen")
        return
    fits := []                      ; what this quest can ask for
    for ask in AsksOf(q.title)
        if (!ask.need || ask.need = t.need)
            fits.Push(ask)
    if (fits.Length = 1 && t.need >= 100 && (fits[1].need || RegExMatch(t.text, "i)pol")))
        Log("Couldn't read `"" t.text "`", but this quest can only mean " fits[1].f), t.kind := "pollen", t.fields := [fits[1].f]
            , t.text := "Collect " t.need " Pollen from the " FieldCalled(fits[1].f) ".", t.HasProp("show") && t.DeleteProp("show")
}
; A quest never changes what it asks for. So when its tasks were read right once, a worse look at the menu later can't make something else of them
SameAsBefore(q) {
    old := FindSame(QTab.list, q.title)
    if (old && old.tasks.Length = q.tasks.Length)
        for i, t in q.tasks {
            o := old.tasks[i]
            if (o.kind != "" && (t.kind = "" || t.need != o.need || TaskPlace(t) != TaskPlace(o)))
                pct := t.pct, TakeTask(t, o), t.pct := pct
        }
    for t in q.tasks
        BookTask(q, t)
}
; ---------------------------------------------------------------- nice and clean again
global GAME_WORDS := ["Pollen", "Token", "Tokens", "Honey", "Collect", "Defeat", "Catch", "Stacks", "Beams", "Lobs", "Anomalies", "Hastate", "Cordate", "Lanceolate", "Gift", "Shining", "Pulsar", "Types", "Seeds", "Drive", "Glitched", "Hours", "Ladybug", "Ladybugs", "Rhino", "Beetle", "Beetles", "Spider", "Scorpion", "Werewolf", "Werewolves", "Mantis", "Mantises", "Strawberry", "Blueberry"
    , "Sunflower", "Pineapple", "Dandelion", "Mushroom", "Flower", "Clover", "Bamboo", "Stump", "Cactus", "Pumpkin", "Mountain", "Coconut", "Pepper", "Forest", "Patch", "Field", "Rose", "White", "Blue"
    , "Planter", "Window", "Sticker", "Science", "Petal", "Bloom", "Booster", "Dispenser", "Treat", "Nectar", "Minute", "Haste", "Focus", "Bomb", "Sprout", "Leaves", "Bubbles", "Vicious", "Obtain"
    , "Complete", "Activate", "Combo", "Challenge", "Round", "Higher", "Then", "Retro", "Swarm", "Hive", "Give", "Mutation", "Times", "Boost", "Talk", "Bear", "Black", "Brown", "Polar", "Mother", "Panda"
    , "Spirit", "From", "With", "Using", "Level", "Gifted", "Royal", "Jelly", "Gumdrops", "Ticket", "Clock", "Wealth", "Convert", "Craft", "Feed", "Plant", "Harvest", "Discover", "Donate", "Share", "Ants"
    , "Army", "Giant", "Flying", "Queen", "Mondo", "Chick", "Tunnel", "King", "Stick", "Inspire", "Melody", "Snowflake", "Glitter", "Enzymes", "Extract", "Bitterberries", "Bees", "Your", "Make", "Spawn"
    , "Link", "Bloom", "Pink", "Cyan", "Violet", "Green", "Scarlet", "Yellow", "Gray", "Goo", "Gummy", "Ability", "Different", "Into", "Each", "Shower", "Meteor", "Memory", "Lights", "Beesmas", "Cream", "Candles", "Feast", "Presents", "Match", "Play", "Sprinkler"]
; The task the way the game means it: "Collect 25,000 Blue Pollen"
TaskText(t) {
    if t.HasProp("show")
        return t.show
    text := CleanWords(t.text)
    text := Trim(RegExReplace(text, "i)[\s.:]*(complete\W*|\(?\d+\s*%\W*|[\d.,oOlIVv|]*\s*/\s*[\d.,\soOlI|]*\D{0,2}|[VvlI]\d+)$"), " ."), out := ""
    loop parse text, " " {
        word := A_LoopField
        if (RegExMatch(word, "^\d[\d.,]*$") && Digits(word) > 999)
            word := Commas(Digits(word))
        out .= (out = "" ? "" : " ") word
    }
    return t.show := RealSentence(RegExReplace(out, "\.\s(?=\w)", ", "))
}
; The name the way the game writes it
CleanTitle(title) {
    title := Trim(RegExReplace(title, "^[^A-Za-z]+")), title := RegExReplace(title, "^(\w+ (?:Bear|Bee))\s?[.;,]\s", "$1: ")
    title := RegExReplace(RegExReplace(title, "(?<=[a-z])1(?![0-9])", "l"), "(?<=[A-Za-z])0(?=[a-z])", "o")
    for b in BEARS                      ; "Po1ar Bear: ..."
        if (A_Index < BEARS.Length && !InStr(title, b.name) && Near(SubStr(title, 1, StrLen(b.name)), b.name) <= 2 && InStr(title, ":"))
            title := b.name SubStr(title, InStr(title, ":"))
    if RegExMatch(title, "^Brown Bear: (.+)$", &m) && !InStr(title, "'s") {      ; "Brown Bear: Sun-Rose-Spide-Pump"
        out := ""
        loop parse RegExReplace(m[1], "\s*[-\x{2013}_~]\s*|\s+", "-"), "-" {
            best := A_LoopField, off := 2.5
            for p in BROWN_PARTS
                if ((n := Letters(StrLower(A_LoopField), StrLower(p))) < off)
                    best := p, off := n
            out .= (out = "" ? "" : "-") best
        }
        return "Brown Bear: " out
    }
    return (q := BookQuest(title)) ? q.name : FixTypos(title)
}
