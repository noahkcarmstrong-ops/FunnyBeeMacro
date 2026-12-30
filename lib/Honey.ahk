; The honey goal: "farm until I have 150,000,000". Reads the honey counter at the top of the game.
global HoneyGoal := "Honey"

; Your honey right now, or 0 when it can't be read. The number is always the same yellow font, so every
; digit gets compared with how the ten digits look. No guessing: if one is unclear, it's 0.
ReadHoney(bmp := 0) {
    static shapes := 0, GX := 6, GY := 8
    if !shapes {
        shapes := []
        for line in ["5 47 74 67 37 3 52 77 42 54 85 37 83 62 2 0 59 85 89 43 0 0 57 90 87 44 0 0 57 89 81 60 2 3 62 78 43 81 55 64 87 33 0 37 86 72 25 1 138"
            , "9 31 69 81 11 0 23 56 86 88 14 0 0 4 75 88 15 0 0 4 75 88 15 0 0 4 75 89 16 0 0 4 75 88 15 0 32 57 84 89 62 35 56 72 82 88 71 57 115"
            , "13 40 81 62 25 4 32 57 43 65 87 47 0 0 0 6 78 60 0 0 0 30 83 39 0 2 33 78 56 7 0 30 86 75 14 0 45 85 88 67 46 14 77 89 89 88 87 80 129"
            , "26 51 82 78 33 10 36 56 40 70 90 48 0 0 0 25 88 46 0 6 57 80 68 11 0 9 44 68 73 28 0 0 0 2 83 78 42 40 38 41 89 79 46 74 90 86 50 16 126"
            , "0 0 16 79 68 4 0 9 69 90 89 16 1 47 71 47 88 12 14 79 38 38 88 11 62 74 31 52 88 31 86 90 90 90 90 88 6 6 6 52 90 26 0 0 0 34 81 10 144"
            , "16 71 85 88 81 28 42 86 62 60 50 12 50 82 31 28 12 0 35 64 62 83 68 26 2 4 0 28 81 78 0 0 0 0 65 87 62 57 56 61 89 60 24 66 89 81 30 7 127"
            , "0 19 51 86 50 8 34 81 63 59 48 11 76 61 3 0 0 0 88 62 50 59 49 12 88 71 40 44 77 61 82 55 1 0 55 87 52 76 26 18 72 58 3 41 79 83 53 9 136"
            , "66 88 85 88 89 72 35 55 56 62 88 71 0 0 1 40 79 22 0 0 12 79 48 1 0 1 51 87 15 0 0 4 83 78 1 0 0 15 89 62 0 0 0 14 84 42 0 0 128"
            , "16 56 65 69 61 18 54 80 18 11 73 45 51 72 10 2 61 40 11 59 79 69 62 7 27 60 31 64 78 41 78 47 0 2 60 86 70 71 12 5 69 80 7 47 88 86 44 10 136"
            , "18 51 67 71 36 2 67 71 14 30 80 33 90 49 0 0 60 76 55 77 45 50 83 85 9 33 42 23 66 84 0 0 0 13 72 62 16 57 59 69 82 20 9 57 90 63 17 0 138"]
            shapes.Push(StrSplit(line, " "))
    }
    own := !bmp, w := 216, h1 := 35
    if own {
        if !UpdateWindow()
            return 0
        x0 := 0, y0 := 0
        bmp := Grab(windowX + windowWidth // 2 - 239 "|" windowY + offsetY + 13 "|" w "|" h1)
    } else
        x0 := Gdip_GetImageWidth(bmp) // 2 - 239, y0 := offsetY + 13
    Gdip_LockBits(bmp, 0, 0, Gdip_GetImageWidth(bmp), Gdip_GetImageHeight(bmp), &stride, &scan0, &data)
    ink := Buffer(w * h1, 0), parts := [], from := -1
    loop w {
        x := A_Index - 1, any := false
        loop h1 {
            c1 := NumGet(scan0, (y0 + A_Index - 1) * stride + (x0 + x) * 4, "uint"), r := c1 >> 16 & 255, g := c1 >> 8 & 255, b := c1 & 255
            if (r > 190 && g > 160 && r - b > 70 && r - g < 70)
                NumPut("uchar", 1, ink, (A_Index - 1) * w + x), any := true
        }
        if (any && from < 0)
            from := x
        else if (!any && from >= 0) {
            if (x - from >= 2)
                parts.Push([from, x])
            from := -1
        }
    }
    Gdip_UnlockBits(bmp, &data)
    if own
        Gdip_DisposeImage(bmp)
    return ReadDigits(ink, parts, w, h1, shapes, GX, GY)
}
ReadDigits(ink, parts, w, h1, shapes, GX, GY) {
    text := "", tall := 0, prev := 0
    for part in parts {
        x0 := part[1], wide := part[2] - x0, top := -1, low := 0
        loop h1 {
            y := A_Index - 1
            loop wide
                if NumGet(ink, y * w + x0 + A_Index - 1, "uchar") {
                    top := top < 0 ? y : top, low := y + 1
                    break
                }
        }
        high := low - top
        if !tall
            tall := high
        if (prev && x0 - prev > tall * 0.7)     ; a gap: here comes the (+20/sec)
            break
        prev := part[2]
        if (high < tall * 0.65) {
            text .= ","
            continue
        }
        look := []
        loop GY {
            j := A_Index - 1
            loop GX {
                i := A_Index - 1, sum := 0
                loop 3 {
                    py := top + ((j * 3 + A_Index - 1) * 2 + 1) * high // (GY * 6)
                    loop 3
                        sum += NumGet(ink, py * w + x0 + ((i * 3 + A_Index - 1) * 2 + 1) * wide // (GX * 6), "uchar")
                }
                look.Push(sum * 10)
            }
        }
        look.Push(wide * 200 / high)
        best := next := 999999, digit := 0
        for n, shape in shapes {
            off := 0
            for k, v in shape
                off += Abs(look[k] - v)
            if (off < best)
                next := best, best := off, digit := n - 1
            else if (off < next)
                next := off
        }
        if (next < best * 1.06 || best > 1500)  ; too close to call, or not a digit at all
            return 0
        text .= digit
    }
    return RegExMatch(text, "^\d{1,3}(,\d{3})*$") ? Integer(StrReplace(text, ",")) : 0
}
; What you type: 150000000, 150,000,000, 150m, 1.5b. A small number like 150 means millions.
Amount(text) {
    text := StrReplace(StrReplace(StrLower(text), ","), " ")
    if !RegExMatch(text, "^(\d+\.?\d*|\.\d+)([kmbt]?)$", &m)
        return 0
    size := Map("", 1, "k", 1000, "m", 1000000, "b", 1000000000, "t", 1000000000000)[m[2]]
    n := Number(m[1]) * size
    return Round(size = 1 && n < 10000 ? n * 1000000 : n)
}
Commas(n) => RegExReplace(String(n), "\G\d+?(?=(\d{3})+(?:\D|$))", "$0,")
ShortHoney(n) {
    for part in [[1000000000000, "T"], [1000000000, "B"], [1000000, "M"], [1000, "K"]]
        if (n >= part[1])
            return RegExReplace(Format("{:.1f}", Floor(n / part[1] * 10) / 10), "\.0$") part[2]
    return n
}
; Switching goals gives you a number that makes sense: the next 50 million you don't have yet.
GoalSwitched() {
    if (S["Goal"] != HoneyGoal) {
        if (!IsNumber(S["GoalAmount"]) || S["GoalAmount"] <= 0 || S["GoalAmount"] > 100000)
            S["GoalAmount"] := 10
        return
    }
    if (IsNumber(S["GoalAmount"]) && S["GoalAmount"] > 100000)
        return
    FindOffset(), now := ReadHoney(), step := now < 10000000 ? 5000000 : now < 1000000000 ? 50000000 : 500000000
    S["GoalAmount"] := now ? (now // step + 1) * step : 100000000
}
; Returns a message if the honey goal can't start.
StartHoney() {
    if (S["Goal"] != HoneyGoal)
        return ""
    if !(goal := Amount(S["GoalAmount"]))
        return "Set how much honey you want. You can type it like 150m or 1.5b."
    S["GoalAmount"] := goal
    if !(now := ReadHoney()) {
        Sleep 500
        now := ReadHoney()
    }
    if !now {
        Snapshot("no-honey")
        return "I can't read your honey. Make sure the honey counter at the top of the game is visible."
    }
    if (now >= goal)
        return "You already have " Commas(now) " honey! Set a bigger goal."
    Stat.honey := Stat.honey0 := now, Stat.honeyTime := A_TickCount
    Log("Honey: " Commas(now) ", going for " Commas(goal))
    return ""
}
; Checked at the hive, right after selling.
HoneyReached() {
    now := ReadHoney()
    if (!now || now < Stat.honey0 * 0.5 || now > Stat.honey * 3 + 100000000)
        return false                    ; can't be right
    Stat.honey := now, Stat.honeyTime := A_TickCount
    Log("Honey: " Commas(now) " of " Commas(S["GoalAmount"]))
    if (now < S["GoalAmount"])
        return false
    Sleep 400
    return ReadHoney() >= S["GoalAmount"]       ; look twice before stopping
}
HoneyLeft() {                           ; minutes, from how fast it went so far
    made := Stat.honey - Stat.honey0, mins := (Stat.honeyTime - Stat.start) / 60000
    if (made <= 0 || mins <= 0)
        return -1
    return Max(0, (S["GoalAmount"] - Stat.honey) / (made / mins) - (A_TickCount - Stat.honeyTime) / 60000)
}
