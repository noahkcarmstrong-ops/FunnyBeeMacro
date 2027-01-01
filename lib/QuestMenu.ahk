; The game's own quest menu (the ? button): all your quests, also the ones that aren't pinned on the screen. Every part has one solid color:
; a title is light, what's left is red, what's done is green. Sizes and colors are from Natro Macro (GPL-3.0).
MenuPart(c) {
    static parts := Map("t", 0xE5F0F7, "r", 0xF46C55, "g", 0x6EFF60, " ", 0x96C3DE)
    for k, want in parts
        if (Abs((c >> 16 & 255) - (want >> 16)) < 26 && Abs((c >> 8 & 255) - (want >> 8 & 255)) < 26 && Abs((c & 255) - (want & 255)) < 26)
            return k
    return "."
}
; The same as ReadBoxes, but for the open menu. An empty list means it isn't open
ReadMenu(bmp, words := true) {
    Gdip_LockBits(bmp, 0, 0, Min(windowWidth, 420), windowHeight, &stride, &scan0, &data)
    Px := (x, y) => MenuPart(NumGet(scan0 + y * stride + x * 4, "uint"))
    runs := [], cur := "", from := 0, top := offsetY + 140, low := windowHeight - 30
    loop low - top {
        y := top + A_Index - 1, n := Map("t", 0, "r", 0, "g", 0, " ", 0, ".", 0), k := "."
        for x in [18, 20, 22, 24, 26]
            n[Px(x, y)]++
        for part, much in n
            if (much >= 3)
                k := part
        k := k = "r" || k = "g" ? "b" : k
        if (k != cur) {
            if (cur = "t" && y - from >= 18 || cur = "b" && y - from >= 26 || cur = "." && y - from >= 34 && y - from <= 46)
                runs.Push({k: cur, a: from, b: y - 1})
            cur := k, from := y
        }
    }
    for r in runs
        if (r.k = "b") {
            most := 0
            for y in [r.a + 3, r.b - 3] {
                green := red := 0
                loop 300
                    (k := Px(13 + A_Index, y)) = "g" ? green++ : k = "r" ? red++ : 0
                if (green + red > 120)
                    most := Max(most, 100 * green / (green + red))
            }
            r.pct := most > 99.3 ? 100 : most
        }
    Gdip_UnlockBits(bmp, &data)
    out := [], last := -99
    for r in runs {
        if (r.k = "t")
            out.Push({title: words ? MenuText(bmp, r, true) : "", y: r.b - 10, tasks: [], complete: false, face: 0, a: r.a}), last := r.b
        else if (out.Length && r.a - last <= 14) {
            last := r.b, q := out[out.Length]
            if (r.k = ".")              ; neither red nor green: that one is finished
                r.pct := 100
            q.tasks.Push(words ? ReadBar(bmp, r, true) : {text: "", pct: r.pct, a: r.a, b: r.b})
        }
    }
    while (out.Length && !out[out.Length].tasks.Length)      ; only its title is in sight, the next page has all of it
        out.Pop()
    return FinishedOnes(out)
}
MenuText(bmp, r, title := false) {
    best := ""
    for mode in [0, 120, 85] {
        text := CutText(bmp, 14, r.a, 292, r.b - r.a + 1, mode)
        if (StrLen(RegExReplace(text, "[^A-Za-z]")) > StrLen(RegExReplace(best, "[^A-Za-z]")))
            best := text
    }
    return CleanTitle(best)
}
MenuShows() {
    UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), n := ReadMenu(bmp, false).Length, Gdip_DisposeImage(bmp)
    return n > 0
}
; Opens the quest menu. False when it doesn't come up
OpenQuests() {
    loop 3 {
        if MenuShows()
            return true
        PointAt(84, offsetY + 120), Sleep(70), Click(), Sleep(150), PointAt(350, offsetY + 100)
        loop 8 {
            Sleep 150
            if MenuShows()
                return (Sleep(250), true)
        }
    }
    return false
}
CloseQuests() {
    if MenuShows()
        PointAt(84, offsetY + 120), Sleep(70), Click(), Sleep(150), PointAt(350, offsetY + 100), Sleep(350)
}
; ---------------------------------------------------------------- typos
; How many letters two words differ
Letters(a, b) {
    row := [0]
    loop StrLen(b)
        row.Push(A_Index)
    loop parse a {
        c := A_LoopField, diag := row[1], row[1] := A_Index
        loop StrLen(b)
            old := row[A_Index + 1], row[A_Index + 1] := Min(diag + (SubStr(b, A_Index, 1) != c), old + 1, row[A_Index] + 1), diag := old
    }
    return row[row.Length]
}
; "Co1lect 20,000 Whit Pollcn from the Clovcr Fteld" -> the words the game really uses
FixTypos(text) {
    out := ""
    loop parse text, " " {
        word := A_LoopField, bare := RegExReplace(word, "^[^A-Za-z]+|[^A-Za-z]+$")
        if (StrLen(bare) >= 4 && RegExMatch(bare, "[a-z]") && !InStr(bare, "'")) {
            best := "", off := 9, known := false
            for good in GAME_WORDS {
                if (good = bare || good "s" = bare || good = bare "s") {
                    known := true
                    break
                }
                ; two wrong letters are fine when it still starts right, otherwise only one
                if (Abs(StrLen(good) - StrLen(bare)) <= 2 && (n := Letters(StrLower(bare), StrLower(good))) < off && n <= (StrLen(bare) >= 5 && SubStr(good, 1, 1) = SubStr(bare, 1, 1) || StrLen(bare) >= 8 ? 2 : 1))
                    best := good, off := n
            }
            if (!known && best != "")
                word := StrReplace(word, bare, best)
        }
        out .= (out = "" ? "" : " ") word
    }
    return out
}
; Everything that can be fixed in a task, in one go
CleanWords(text) {
    text := FixTypos(FixWords(RegExReplace(text, "\b[oO]{3}\b", "000")))
    while (new := RegExReplace(text, "(\d)[ .,](\d{3})(?=\D|$)", "$1$2")) != text     ; 20.000 000 -> 20000000
        text := new
    ; millions of one color and then a word nobody can read: that's pollen
    return RegExReplace(text, "i)^(\W*collect \d{4,} (?:red|blue|white)) (?!tok|pet|boo|goo)[A-Za-z]{4,8}(?=\W*\d|\W*$)", "$1 Pollen")
}
global QUEST_NAMES := ["Aromatic Pie", "Beetle Brew", "Candied Beetles", "Exotic Salad", "Extreme Stir-Fry", "High Protein", "Ladybug Poppers", "Mantis Meatballs", "Prickly Pears", "Pumpkin Pie"
    , "Scorpion Salad", "Spiced Kebab", "Spider Pot-Pie", "Spooky Stew", "Strawberry Skewers", "Teriyaki Jerky", "Thick Smoothie", "Trail Mix", "Petal Tabbouleh", "Mashed Blooms", "Abilities"
    , "Bombard", "Booster", "Clean-Up", "Extraction", "Flowers", "Medley", "Picnic", "Pine Trees", "Pollen", "Scavenge", "Skirmish", "Tango", "Petals", "Mushrooms", "Rampage", "Roses", "Strawberries"]
