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
    best := 0, off := 999
    for mode in [85, 100, 0, 120] {
        t := {text: menu ? CutText(bmp, 16, r.a, 288, r.b - r.a + 1, mode) : CutText(bmp, 6, r.a - 1, 250, r.b - r.a + 3, mode)}
        if (StrLen(t.text) < 5)
            continue
        ReadTask(t), miss := Abs(t.pct - r.pct) + (t.kind = "" ? 25 : 0) + (t.need ? 0 : 20)
        if (miss < off)
            best := t, off := miss
        if (off < 1.5)
            break
    }
    if !best
        best := {text: "?", kind: "", have: 0, need: 0, pct: 0, fields: []}
    best.raw := best.text, best.a := r.a, best.b := r.b
    ; "...complete Round 10 or higher. 0/1": the number that counts is the one at the end, if it fits the bar
    if (RegExMatch(best.text, "([\d.,]*\d)\s*/\s*([\d.,]*\d)\D*$", &m) && (n := Digits(m[2])) && Abs(100 * Digits(m[1]) / n - r.pct) < 1.5)
        best.have := Digits(m[1]), best.need := n, best.pct := r.pct
    if (Abs(best.pct - r.pct) > 1.5 && best.need > 0)     ; the number was misread, the bar never is
        best.have := Round(best.need * r.pct / 100)
    best.pct := r.pct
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
    for path in ["pictures\" name ".png", "pictures\" name ".jpg", "pictures\from your game\" name ".png"]
        if FileExist(path) && (bmp := Gdip_CreateBitmapFromFile(path)) > 0
            return cache[name] := bmp
    return 0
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
            q.every := q.tasks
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
            q.every := q.tasks, q.boxes := fresh[i].tasks, q.bars := false
        DirCreate "pictures\from your game"
        for q in list {                 ; the little face in front is the icon in the Quests tab. It stays on this PC
            file := "pictures\from your game\" (who := BEARS[BearOf(q.title)].name) ".png"
            if (InStr(q.title, who) && !FileExist(file))
                face := FaceOf(bmp, q.y + 10), Gdip_SaveBitmapToFile(face, file), Gdip_DisposeImage(face)
        }
    }
    for q in list
        q.tasks := Left(q.every)
    if own
        Gdip_DisposeImage(bmp)
    SeenQuests(list)
    return list
}
; ---------------------------------------------------------------- nice and clean again
global GAME_WORDS := ["Pollen", "Token", "Tokens", "Honey", "Collect", "Defeat", "Catch", "Ladybug", "Ladybugs", "Rhino", "Beetle", "Beetles", "Spider", "Scorpion", "Werewolf", "Werewolves", "Mantis", "Mantises", "Strawberry", "Blueberry"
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
    if (t.kind = "pollen" && t.need > 0 && RegExMatch(text, "i)^\W*c[o0][l1I|]{2}ect\b") && Near(text, "Pollen") <= 1 && !t.HasProp("petals")) {
        f := NamedField(text), f := f = "" && t.fields.Length = 1 ? t.fields[1] : f
        return t.show := "Collect " Commas(t.need) " " (t.HasProp("color") ? t.color " " : "") "Pollen" (f = "" ? "" : " from the " f " " (f = "Pineapple" || f = "Pumpkin" || f = "Pepper" ? "Patch" : f = "Pine Tree" ? "Forest" : "Field"))
    }
    text := Trim(RegExReplace(text, "[\s.:]*[\d.,oOlI|]*\s*/\s*[\d.,\soOlI|]*\D{0,2}$"), " ."), out := ""
    loop parse text, " " {
        word := A_LoopField
        if (RegExMatch(word, "^\d[\d.,]*$") && Digits(word) > 999)
            word := Commas(Digits(word))
        out .= (out = "" ? "" : " ") word
    }
    return t.show := out
}
; The name the way the game writes it
CleanTitle(title) {
    title := Trim(RegExReplace(title, "^[^A-Za-z]+"))
    title := RegExReplace(RegExReplace(title, "(?<=[a-z])1(?![0-9])", "l"), "(?<=[A-Za-z])0(?=[a-z])", "o")
    for b in BEARS                      ; "Po1ar Bear: Mashed B1ooms"
        if (A_Index < BEARS.Length && !InStr(title, b.name) && Near(SubStr(title, 1, StrLen(b.name)), b.name) <= 2)
            return b.name SubStr(title, StrLen(b.name) + 1)
    num := RegExMatch(title, "\s\d+$", &m) ? m[0] : "", bare := RegExReplace(title, "\s\d+$")
    for known in BLACK_QUESTS
        if (Abs(StrLen(bare) - StrLen(known)) <= 1 && Near(bare, known) <= (StrLen(known) > 9 ? 2 : 1))
            return known num
    at := InStr(title, ":"), name := Trim(SubStr(title, at + 1)), best := "", title := RegExReplace(title, "^((?:\w+ (?:Bear|Bee)))[.;,]", "$1:"), at := InStr(title, ":"), name := Trim(SubStr(title, at + 1)), off := Max(1, StrLen(name) // 4) + 0.5
    for known in QUEST_NAMES
        if (Abs(StrLen(known) - StrLen(name)) <= 2 && (n := Letters(StrLower(name), StrLower(known))) < off)
            best := known, off := n
    return best != "" && at ? SubStr(title, 1, at) " " best : FixTypos(title)
}
