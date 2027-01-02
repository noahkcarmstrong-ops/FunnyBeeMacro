; The game's own quest menu (the ? button): all your quests, also the ones that aren't pinned on the screen. Measured on a real picture of it:
; the menu is 306 wide. A light bar, 30 high, is a quest's name, with the face of who gave it on the left. Every red and green bar under it,
; 40 high with 10 in between, is one of its tasks, until the next name. Inside a bar the text is dark on one solid color. Event quests have a
; green name bar with white letters ("h"), and tasks that are finished slowly change their shade of green.
MenuPart(c) {
    r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
    return Min(r, g, b) > 205 && Max(r, g, b) - Min(r, g, b) < 42 ? "t" : Abs(r - 0xF4) < 32 && Abs(g - 0x6C) < 34 && Abs(b - 0x55) < 34 ? "r" : g > 205 && g - r > 55 && g - b > 70 ? "g" : g > 145 && g < 200 && r < 95 && b < 125 && g - r > 75 && g - b > 50 ? "h" : "."
}
; Every quest in sight: [{title, tasks, complete, a, face}]. Empty means the menu isn't open. Without words it only takes a few milliseconds
ReadMenu(bmp, words := true) {
    Gdip_LockBits(bmp, 0, 0, Min(windowWidth, 420), windowHeight, &stride, &scan0, &data)
    Px := (x, y) => MenuPart(NumGet(scan0 + y * stride + x * 4, "uint"))
    runs := [], cur := "", from := 0, top := offsetY + 150, low := windowHeight - 20
    loop low - top + 1 {
        y := top + A_Index - 1, k := "."
        if (y < low) {
            light := (Px(43, y) = "t") + (Px(46, y) = "t") + (Px(270, y) = "t") + (Px(278, y) = "t")
            bar := 0
            for x in [12, 14, 16, 291, 293, 295]
                bar += (p := Px(x, y)) = "r" || p = "g"
            event := (Px(43, y) = "h") + (Px(46, y) = "h") + (Px(270, y) = "h") + (Px(278, y) = "h")
            k := light >= 3 ? "t" : event >= 3 ? "h" : bar >= 5 ? "b" : "."
        }
        if (k != cur) {
            if ((cur = "t" || cur = "h") && y - from >= 24 || cur = "b" && y - from >= 35)      ; whole ones only. Cut off at the edge? The next page has it
                runs.Push({k: cur, a: from, b: y - 1})
            cur := k, from := y
        }
    }
    for r in runs
        if (r.k = "b") {
            green := 0                  ; along the very top of the bar, where no letters are
            loop 284
                green += Px(10 + A_Index, r.a + 3) = "g"
            r.pct := green >= 280 ? 100 : green / 2.84
        }
        else {                          ; the box behind the name. A tick is 18 bright dots in it, without one there's not a single one
            r.pin := 0, mid := (r.a + r.b) // 2
            loop 14 {
                y := mid - 8 + A_Index
                loop 13
                    c := NumGet(scan0 + y * stride + (283 + A_Index) * 4, "uint"), r.pin += Min(c >> 16 & 255, c >> 8 & 255, c & 255) > 205
            }
        }
    Gdip_UnlockBits(bmp, &data)
    out := [], last := -99, mine := false
    for r in runs {
        if (r.k != "b")
            out.Push({title: words ? MenuTitle(bmp, r.a, r.b, r.k = "h") : "", event: r.k = "h", pin: r.pin >= 8, bar: r, y: r.b - 10, tasks: [], complete: false, face: words ? Gdip_CloneBitmapArea(bmp, 5, Max(0, r.a), 36, 36) : 0, a: r.a}), last := r.b, mine := true
        else {
            if (r.a - last > 16 && !mine)        ; its name is off the top of the screen. AddPage knows whose tasks these are
                out.Push({title: "", y: r.a, tasks: [], complete: false, face: 0, a: r.a}), mine := true
            last := r.b
            if mine
                out[out.Length].tasks.Push(words ? ReadBar(bmp, r, true) : {text: "", pct: r.pct, a: r.a, b: r.b})
        }
    }
    return FinishedOnes(out)
}
MenuTitle(bmp, a, b, event := false) {
    best := ""
    for mode in [0, 120, 90] {
        text := Trim(CleanText(bmp, 42, a, 236, b - a + 1, mode, event), " .,:;|_")
        if (StrLen(RegExReplace(text, "[^A-Za-z]")) > StrLen(RegExReplace(best, "[^A-Za-z]")))
            best := text
    }
    return best = "" ? "A name I couldn't read" : CleanTitle(best)
}
; Reads a piece of the menu like a printed page: everything dark becomes black, the red, green or light behind it white, and then 4 times bigger
CleanText(bmp, x, y, w, h, mode, light := false) {
    small := Gdip_CreateBitmap(w, h), ink := [], ink.Length := w * h
    Gdip_LockBits(bmp, x, y, w, h, &st1, &p1, &d1), Gdip_LockBits(small, 0, 0, w, h, &st2, &p2, &d2)
    loop w {
        i := A_Index - 1, least := 255
        loop h {
            c := NumGet(p1 + (A_Index - 1) * st1 + i * 4, "uint"), hi := Max(c >> 16 & 255, c >> 8 & 255, c & 255), lo := Min(c >> 16 & 255, c >> 8 & 255, c & 255)
            v := Max(0, Min(255, light ? (lo - 110) * 255 // 130 : (200 - hi) * 255 // 140))      ; light: white letters
            ink[(A_Index - 1) * w + i + 1] := v, least := Min(least, v)
        }
        loop h                          ; dark from top to bottom is where the green ends, not a letter
            v := 255 - (ink[(A_Index - 1) * w + i + 1] - least), NumPut("uint", 0xFF000000 | v << 16 | v << 8 | v, p2 + (A_Index - 1) * st2 + i * 4)
    }
    Gdip_UnlockBits(bmp, &d1), Gdip_UnlockBits(small, &d2)
    big := Gdip_CreateBitmap(w * 4 + 80, h * 4 + 80), gfx := Gdip_GraphicsFromImage(big), Gdip_SetInterpolationMode(gfx, 7), Gdip_GraphicsClear(gfx, 0xFFFFFFFF)
    Gdip_DrawImage(gfx, small, 40, 40, w * 4, h * 4, 0, 0, w, h), Gdip_DeleteGraphics(gfx), text := ""
    try for line in OcrLines(big, mode)
        text .= (text = "" ? "" : " ") line.text
    Gdip_DisposeImage(big), Gdip_DisposeImage(small)
    return Trim(text)
}
MenuShows() {
    UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), list := ReadMenu(bmp, false), Gdip_DisposeImage(bmp)
    for q in list
        if q.tasks.Length
            return true
    return false
}
; Like Sleep, but Stop gets through at any moment
global StopAt := -1, BusySince := 0, Starting := false
Nap(ms) {
    end := A_TickCount + ms
    loop {
        if (StopAt >= BusySince)
            throw StopRun("stopped")
        if ((left := end - A_TickCount) <= 0)
            return
        Sleep Min(left, 15)
    }
}
; Opens the quest menu. False when it doesn't come up
OpenQuests() {
    loop 3 {
        if MenuShows()
            return true
        PointAt(84, offsetY + 120), Nap(70), Click(), Nap(150), PointAt(350, offsetY + 100)
        loop 8 {
            Nap(150)
            if MenuShows()
                return (Nap(250), true)
        }
    }
    return false
}
CloseQuests() {
    if MenuShows()
        PointAt(84, offsetY + 120), Nap(70), Click(), Nap(150), PointAt(350, offsetY + 100), Nap(350)
}
; ---------------------------------------------------------------- pinning
; Ticks the box of this one quest and unticks all others, so the small list on the screen shows just what it's working on. "" unpins all
global PinnedQuest := "?"
SameTitle(a, b) => a = b || Letters(StrLower(a), StrLower(b)) <= StrLen(b) // 8
PinOnly(title) {
    global PinnedQuest
    if (PinnedQuest = title)
        return true
    Status(title = "" ? "Unpinning your quests" : "Pinning " title), Steer("")
    if !OpenQuests()
        return false
    PointAt(150, offsetY + 300)
    loop 50
        Click("WheelUp 1"), Nap(12)
    Nap(450), before := "", same := 0, found := title = "", clicks := Map(), old := PinnedQuest, freed := old = ""
    loop 90 {
        UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), now := "", click1 := 0
        for q in ReadMenu(bmp, false) {
            now .= q.a " " q.tasks.Length " "
            if (click1 || !q.HasProp("bar") || !q.pin && found && (freed || old = "?"))
                continue
            name := MenuTitle(bmp, q.bar.a, q.bar.b, q.event), want := title != "" && SameTitle(name, title)
            if (old != "?" && !q.pin && SameTitle(name, old))
                freed := true
            if (want && q.pin)
                found := true
            else if (q.pin != want && clicks.Get(name, 0) < 2)
                clicks[name] := clicks.Get(name, 0) + 1, click1 := (q.bar.a + q.bar.b) // 2
        }
        Gdip_DisposeImage(bmp)
        if click1 {
            PointAt(290, click1), Nap(80), Click(), Nap(120), PointAt(150, offsetY + 300), Nap(250), before := ""
            continue                    ; the same page once more, to see if it worked
        }
        if (found && freed)             ; it knew what was pinned, so there's nothing more to look for
            break
        same := now = before ? same + 1 : 0, before := now
        if (same >= 2)
            break
        Click("WheelDown 1"), Nap(same ? 450 : 330)
    }
    CloseQuests()
    Log(!found ? "Couldn't find " title " to pin it" : title = "" ? "Nothing pinned" : "Pinned only " title)
    static missed := 0
    missed := found ? 0 : missed + 1, PinnedQuest := found || missed >= 3 ? title : "?"
    return found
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
    text := RegExReplace(text, "i)^(\w+) [Il|!](?= [A-Z])", "$1 1")          ; "Obtain I Red Drive"
    text := RegExReplace(RegExReplace(text, "(?<=\s)[|](?=\s)", "1"), "\bI[O0]\b", "10")
    text := FixTypos(FixWords(RegExReplace(text, "\b[oO]{3}\b", "000")))
    while (new := RegExReplace(text, "(\d)[ .,](\d{3})(?=\D|$)", "$1$2")) != text     ; 20.000 000 -> 20000000
        text := new
    ; millions of one color and then a word nobody can read: that's pollen
    return RegExReplace(text, "i)^(\W*collect \d{4,} (?:red|blue|white)) (?!tok|pet|boo|goo)[A-Za-z]{4,8}(?=\W*\d|\W*$)", "$1 Pollen")
}
