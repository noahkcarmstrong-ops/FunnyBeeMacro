; Your real movespeed, read from the game's own System page (the cog). Boots, amulets, Hasty Bee:
; whatever you wear is already in that number. The rest is math, redone many times a second from the icons at
; the top: +10% for each Haste, +4 for bear form, +24 for Gummy, x2 for Haste+, x1.2 for Oil, x1.25 for Smoothie.
; The field edges measure how far you really got. Only when that doesn't fit the math any more it reads the page again.
global BoostSeen := -99999            ; when Haste, a bear or anything else that makes you faster was last at the top
global TabOff := 0, SpeedTime := 0, SpeedTries := 0  ; when it was last read, and how often that failed

global SpeedSame := false, SpeedDoubt := "", DoubtAt := 1, SpeedNow := 0, SpeedWhy := ""
LiveSpeed(v, why) {
    global SpeedNow := v, SpeedWhy := why
}
; Does what we measure in the field still fit the math? New boots or a new Hasty Bee show up here.
DoubtSpeed(why := "") {
    global SpeedDoubt
    if SpeedSame                        ; read it again once already, and it was still the same number. Opening that page every time only costs 10 seconds
        return
    if (why = "" && !OnBear && FixCount >= 12 && Abs(SpeedFix - DoubtAt) > 0.07)
        why := "you move " Round(SpeedFix * 100) "% of what the math says"
    if (why != "")
        SpeedDoubt := why
}
; Before leaving the hive: read the base speed again, but only when there's a reason to.
; It remembers how far down the page the movespeed was, so it's quick.
CheckSpeed() {
    static row := Integer(IniRead(INI, "Speed", "row", 0)), tried := 0
    global SpeedDoubt, DoubtAt, SpeedTries, SpeedTime
    ; The last number the game itself confirmed wins from whatever ended up in the settings
    sure1 := IniRead(INI, "Speed", "was", "")
    if (S["SpeedMode"] = "Auto" && IsNumber(sure1) && sure1 != S["Speed"])
        Log("Movespeed back to " sure1 ", the last one the game confirmed"), S["Speed"] := sure1, SaveSettings(), SetSpeed(), ForgetFixes()
    ; Read not long ago, like before an update? Then that still counts. If it changed, the field edges notice
    if (!SpeedTime && IniRead(INI, "Speed", "game", "") = GameId() && IniRead(INI, "Speed", "was", "") = S["Speed"])
        try if (DateDiff(A_NowUTC, IniRead(INI, "Speed", "at"), "Hours") < 6)
            SpeedTime := A_TickCount
    if (S["SpeedMode"] != "Auto")
        return
    DoubtSpeed()
    if (SpeedTime && SpeedDoubt = "" && A_TickCount - SpeedTime < 1800000 || SpeedTries >= 2 && A_TickCount - tried < 300000 || SpeedBoosted() || A_TickCount - BoostSeen < 9000)    ; Haste would be in the number too, and the page keeps the old number for a while
        return
    if (SpeedDoubt != "")
        Log("Checking your base speed again: " SpeedDoubt)
    was := S["Speed"]
    loop 3 {
        if ReadSpeed(&row, A_Index = 1) {
            IniWrite row, INI, "Speed", "row"
            global SpeedSame := SpeedDoubt != "" && Abs(S["Speed"] - was) < 1
            SpeedDoubt := "", DoubtAt := OnBear || S["Speed"] != was ? 1 : SpeedFix     ; a new speed: the old correction is gone
            return
        }
        if SpeedBoosted()
            return
        row := 0, Wait(300)
    }
    SpeedDoubt := "", SpeedTries++, tried := A_TickCount   ; it never gives up, but after two misses it waits 5 minutes between tries
}
ReadSpeed(&row, quick) {
    global SpeedTime, SpeedTries
    Status("Reading your movespeed"), t0 := A_TickCount
    list := SeesQuests()
    if !OpenSystemPage(list) {
        Log("Couldn't open the System page (window " RealW "x" RealH ", buttons x" UiSize ", top " offsetY "). Using " S["Speed"])
        Snapshot("no-system-page")
        return false
    }
    v := 0, before := "?", same := 0, votes := Map(), about := ""
    PointAt(150, windowHeight // 2)
    ; Fast the first time: big steps that still overlap, and straight to where it was last time. If that misses, slow and careful.
    loop quick ? 5 : 8                  ; start at the top of the page
        Click("WheelUp " (quick ? 10 : 5)), Wait(quick ? 15 : 30)
    skip := quick ? Max(0, row - 1) : 0, step := quick ? 3 : 1, down := skip
    loop skip
        Click("WheelDown 1"), Wait(quick ? 14 : 35)
    Wait(quick ? 110 : 250)
    loop quick ? 12 : 26 {
        at := A_Index
        UpdateWindow()
        bmp := Grab(windowX "|" windowY "|" Min(windowWidth, 420) "|" windowHeight)
        reads := []
        for mode in [85, 0, 100] {      ; two looks have to agree
            lines := PageText(bmp, mode)
            if (n := FindSpeed(lines)) {
                key := Format("{:.2f}", n), votes[key] := votes.Get(key, 0) + 1
                if (votes[key] >= 2)    ; also counts when the second look is one scroll further
                    v := n
                reads.Push(n)
            }
            for l in lines {
                if (l.text ~= "i)sp[ec]{2}d")
                    about .= l.text "|"
                if (RegExMatch(l.text, "i)jump\s*p\w+\D{0,4}(\d{2,3})", &j) && j[1] >= 40 && j[1] <= 200 && j[1] != JumpPower)
                    Log("Jump power from the game: " j[1]), SetJump(Number(j[1]))
            }
            if (A_Index = 1) {
                page := ""
                for l in lines
                    page .= l.text "|"
            }
            if (v || (A_Index = 2 && !reads.Length))
                break
        }
        if (S["Debug"] && !v && !quick && at <= 26 && Mod(at, 4) = 1)
            Gdip_SaveBitmapToFile(bmp, A_ScriptDir "\logs\speed-miss-" Format("{:02}", at) ".jpg")
        if (v || page ~= "i)sp[ec]{2}d")
            Gdip_SaveBitmapToFile(bmp, A_ScriptDir "\logs\speed-page.jpg")
        Gdip_DisposeImage(bmp)
        if v
            row := down
        same := page = before ? same + 1 : 0
        if (v || same >= 2)             ; found it, or this really is the bottom
            break
        before := page
        PointAt(150, windowHeight // 2)
        loop step
            Click("WheelDown 1"), Wait(quick ? 14 : 0)
        down += step
        Wait(quick ? 100 : 180)
    }
    MenuTab(252, TabOff), ClosePage()   ; close it again
    if ((list || Quest.on) && !SeesQuests())
        MenuTab(84, TabOff)             ; and put your quest list back
    if SpeedBoosted() {                 ; a boost started while reading, so don't trust it
        Log("A boost started while reading the movespeed. Trying later")
        return false
    }
    if !v {
        Log("Couldn't find the movespeed on the System page. Using " S["Speed"] " (saw: " SubStr(about, 1, 300) ")")
        return false
    }
    ; Another number than last time? Once it read 33.8, and that was 26 with three Haste that had just run out: then every way is 30% off.
    ; So a new one only counts when it says the same again a minute later
    if (Abs(v - Number(S["Speed"])) > 0.05 && IniRead(INI, "Speed", "was", "") != "") {
        seen := StrSplit(IniRead(INI, "Speed", "maybe", ""), "|")
        if !(seen.Length = 2 && Abs(Number(seen[1]) - v) < 0.05 && DateDiff(A_NowUTC, seen[2], "Seconds") >= 45) {
            if !(seen.Length = 2 && Abs(Number(seen[1]) - v) < 0.05)
                IniWrite Format("{:g}", v) "|" A_NowUTC, INI, "Speed", "maybe"
            Log("The page says movespeed " Format("{:g}", v) ", last time it was " S["Speed"] ". Looking once more later before I believe it")
            SpeedTime := A_TickCount - 1740000, SpeedTries := 0
            return true
        }
        ForgetFixes()
    }
    IniDelete INI, "Speed", "maybe"
    if (v != S["Speed"])
        Log("Movespeed changed from " S["Speed"] " to " Format("{:g}", v))
    Log("Movespeed from the game: " Format("{:g}", v) ", read in " Round((A_TickCount - t0) / 1000, 1) " s")
    S["Speed"] := Format("{:g}", v), SpeedTime := A_TickCount, SpeedTries := 0
    SaveSettings(), SetSpeed()
    IniWrite(A_NowUTC, INI, "Speed", "at"), IniWrite(S["Speed"], INI, "Speed", "was"), IniWrite(GameId(), INI, "Speed", "game")
    return true
}
; Clicks the cog and checks that its page came up. If the button isn't exactly there, looks around a bit.
OpenSystemPage(list) {
    global TabOff, PageOpen
    for off in [0, -14, 14] {
        MenuTab(252, off, 160)
        t0 := A_TickCount, open := false
        while (!open && A_TickCount - t0 < 900)      ; go on the moment it's there
            open := SystemPage()
        if open {
            TabOff := off, PageOpen := true
            return true
        }
        PageOpen := true                ; not sure, so it gets checked later
        if (list && !SeesQuests())      ; hit another button: put the quest list back
            MenuTab(84, off)
    }
    return false
}
; A click can get lost, and then the page covers the left of the field for the whole trip. So look if it's really gone.
global PageOpen := false
ClosePage() {
    global PageOpen
    loop 4 {
        ; It slides in and out, so one look can catch it halfway. Only what stays the same for a few looks counts, open as well
        ; as gone: clicking when it's just sliding away opens it again. Reading takes a while, so it counts looks, not time
        gone := open := 0
        loop 14 {
            SystemPage() ? (open++, gone := 0) : (gone++, open := 0)
            if (gone >= 3)
                return PageOpen := false
            if (open >= 5)
                break
            Wait(100)
        }
        Log("The System page is still open, closing it")
        MenuTab(252, A_Index = 3 ? 0 : TabOff, 500)
    }
    Log("The System page doesn't close"), Snapshot("page-stays-open")
}
; Is a page of the game's own menu open over the left of the field? All of them have the same blue-gray along their edges. Costs next to nothing
PageThere() {
    UpdateWindow(), hits := 0
    bmp := Grab(windowX "|" windowY + offsetY + 225 "|300|640")
    loop 13
        for x in [6, 290]
            v := Rgb(Gdip_GetPixel(bmp, x, A_Index * 48) & 0xFFFFFF), hits += Abs(v[1] - 203) < 9 && Abs(v[2] - 219) < 9 && Abs(v[3] - 242) < 9
    Gdip_DisposeImage(bmp)
    return hits >= 12
}
; The System page once stayed open for a whole trip: it hid the flowers, blocked the clicks, and then the way home went wrong too.
; So whatever we think we closed, now and then it looks
WatchPage(now := false) {
    static last := 0
    if (!now && A_TickCount - last < 2500)
        return
    last := A_TickCount
    if (!PageThere() || (Wait(200), !PageThere()))
        return
    hold := WantHold, Steer(""), LetGo()
    loop 3 {
        if !PageThere()
            break
        Mistake("a page of the game was open"), Log("The System page is open, closing it"), MenuTab(252, A_Index = 2 ? 0 : TabOff, 500)
    }
    global PageOpen := false
    Zoom("zoomout")                     ; the wheel can have zoomed in meanwhile
    if hold
        HoldMouse()
}
SystemPage() {
    UpdateWindow()
    bmp := Grab(windowX "|" windowY "|" Min(windowWidth, 420) "|" windowHeight), text := ""
    for mode in [0, 100]
        for l in PageText(bmp, mode)
            text .= l.text "|"
    Gdip_DisposeImage(bmp)
    hits := 0
    for word in ["System", "Promo", "Redeem", "Options", "Music", "Pollen Text", "Trade Req", "Auto-Jelly", "Character", "Movespeed", "Jump Power", "Attack", "Capacity", "Convert", "Instant", "Bomb Pollen", "Flame Pollen", "Per Pollen", "At Hive", "Unique", "Effective", "Critical", "Defense"]
        hits += InStr(text, word) > 0
    return hits >= 3
}
; Your inventory covers a sixth of the screen. Left open by accident it hides flowers, tokens and quests, so close it.
InventoryOpen() {
    UpdateWindow(), cells := 0, bar := 0, tall := Min(windowHeight - offsetY - 130, 760)
    bmp := Grab(windowX "|" windowY + offsetY + 130 "|330|" tall)
    loop 8 {                            ; light squares with darker gaps between them
        y := 110 + A_Index * 75
        if (y >= tall)
            break
        a := Rgb(Gdip_GetPixel(bmp, 87, y) & 0xFFFFFF), b := Rgb(Gdip_GetPixel(bmp, 78, y) & 0xFFFFFF), c := Rgb(Gdip_GetPixel(bmp, 11, y) & 0xFFFFFF)
        cells += Min(a[1], a[2], a[3]) > 212 && Min(c[1], c[2], c[3]) > 205 && a[1] - b[1] > 35
    }
    loop 30 {                           ; and the gray bar with the search box above it
        v := Rgb(Gdip_GetPixel(bmp, 4 + A_Index * 4, 32) & 0xFFFFFF)
        bar += Min(v[1], v[2], v[3]) > 150 && Max(v[1], v[2], v[3]) < 225 && Max(v[1], v[2], v[3]) - Min(v[1], v[2], v[3]) < 24
    }
    Gdip_DisposeImage(bmp)
    return cells >= 5 && bar >= 24
}
CloseInventory() {
    loop 3 {
        if (!InventoryOpen() || (Wait(250), !InventoryOpen()))
            return
        Log("Your inventory is open, closing it"), MenuTab(28, 0, 500)
    }
}
SpeedBoosted() {
    now := DetectMovespeed(&a, &b)
    return now > base_movespeed * (hasty_guard ? 1.1 : 1) * (gifted_hasty ? 1.15 : 1) * 1.01
}
MenuTab(x, down := 0, rest := 350) {
    UpdateWindow()
    PointAt(x, offsetY + 120 + down)
    Wait(60)
    Click
    Wait(90)
    PointAt(440, offsetY + 100)
    Wait(rest)
}
SeesQuests() => HasTasks(ReadQuests())
PageText(bmp, mode) {
    y0 := offsetY + 145, w := 330, h2 := Min(760, windowHeight - 60 - y0)
    big := Gdip_CreateBitmap(w * 3, h2 * 3), gfx := Gdip_GraphicsFromImage(big)
    Gdip_SetInterpolationMode(gfx, 7)
    Gdip_DrawImage(gfx, bmp, 0, 0, w * 3, h2 * 3, 0, y0, w, h2)
    Gdip_DeleteGraphics(gfx)
    lines := []
    try lines := OcrLines(big, mode)
    catch Error as e
        Log("Couldn't read text: " e.Message)
    Gdip_DisposeImage(big)
    return lines
}
; Finds "Movespeed 28.6" in text lines, also when the number ended up in its own piece.
FindSpeed(lines) {
    for l in lines {
        if (!(l.text ~= "i)(m?ove|walk)\s*-?\s*sp[ec]{2}d") || l.text ~= "i)\bbees?\b")
            continue
        if (n := SpeedNumber(RegExReplace(l.text, "i)^.*sp[ec]{2}d")))
            return n
        for o in lines
            if (o != l && o.x > l.x && Abs(o.y - l.y) < 24 && (n := SpeedNumber(o.text)))
                return n
    }
    return 0
}
SpeedNumber(text) {
    text := RegExReplace(StrReplace(text, ",", "."), "(\d)\s*\.\s*(\d)", "$1.$2")
    if (InStr(text, "%") || !RegExMatch(text, "\d+(\.\d+)?", &m))
        return 0
    n := Number(m[0])
    return n >= 14 && n <= 80 ? n : 0
}
; If the page can't be read, learn it from how fast the field really goes by.
LearnSpeed() {
    global SpeedFix
    if (S["SpeedMode"] != "Auto" || SpeedTime || FixCount < 8 || Abs(SpeedFix - 1) < 0.04 || SpeedBoosted())
        return
    S["Speed"] := Format("{:.1f}", S["Speed"] * (1 + (SpeedFix - 1) / 2)), SpeedFix := 1 + (SpeedFix - 1) / 2
    Log("Learned movespeed: " S["Speed"])
    SaveSettings(), SetSpeed()
}
; Turning into a bear changes your speed in the middle of a run. The macro keeps one correction for normal
; and one for bear form, both learned from how fast the field really goes by, and swaps them at once.
global OnBear := 0, BearNew := 0, SpeedFixes := Map(0, 1, 1, 1)
; Filter the actual additive speed and the field correction together. Repeated reads of
; the same frame don't prove a morph ended when another icon briefly covers its face.
BearForm(bonus, now := unset) {
    global OnBear, BearNew, SpeedFix, SpeedFixes
    static maybe := 0, since := 0, current := 0, loaded := false
    now := now ?? A_TickCount
    if !loaded
        SpeedFixes[1] := Max(0.9, Min(1.12, Number(IniRead(INI, "Speed", "bearV2", 1)))), loaded := true
    if (bonus != maybe)
        maybe := bonus, since := now
    if (bonus = current || now - since < (bonus ? 45 : 200))
        return current
    current := bonus, on := bonus > 0
    if (on = OnBear)
        return current
    KeepFix()
    OnBear := on, SpeedFix := SpeedFixes[on], BearNew := 6
    Log(on ? "Bear form +" current ", correction x" Round(SpeedFix, 2) : "Back to normal form")
    return current
}
; A new base speed: what it learned with the old one is no good
ForgetFixes() {
    global SpeedFix := 1, SpeedFixes := Map(0, 1, 1, 1)
    IniDelete INI, "Speed", "bearV2"
}
KeepFix() {
    if (!Here || FixCount < 6 || BearNew > 0)
        return
    SpeedFixes[OnBear] := Max(0.9, Min(1.12, SpeedFix))
    if OnBear
        IniWrite Round(SpeedFixes[OnBear], 2), INI, "Speed", "bearV2"
}
