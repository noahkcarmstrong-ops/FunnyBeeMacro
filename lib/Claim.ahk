; Claims a hive when you just joined a server and don't have one yet.
; Everybody with a hive respawns on it, and its prompt shows right away. So a respawn without any prompt
; means there's no hive. One can be lag, so it takes two in a row, and then the wall of hives has to be
; in sight too. From the spawn it walks to hive 1 (next to the ramp) and along all six until the game says
; "Claim Hive". It only ever presses E on those words. Route, distances and images from Natro Macro (GPL v3).
global HIVE_GAP := 9.15                 ; tiles from one hive to the next
global HiveMisses := 0                  ; respawns in a row without a hive prompt
bitmaps["claimhive"] := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAADMAAAAUCAMAAAFg0cUAAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAGUExURff/+QAAAJz6Ds8AAAACdFJOU/8A5bcwSgAAAAlwSFlzAAAOwgAADsIBFShKgAAAAGNJREFUKFPtj9sKgDAMQ+3//7TNZbYbok8KgoexLEk32BaBlVDzZA2QTmqBujlzMnnEcwN35tbZVspQ2EqIsseq3iAEw0jJRcPto82UzRMd/r1wShZbaPTAKVls0Yr/zlt3InZhnwMqg6pSYgAAAABJRU5ErkJggg==")

; What does the prompt at the top say? "claim" = a free hive, "own" = your hive, "other" = something else.
PromptKind() {
    if SeesPrompt("claimhive")
        return "claim"
    if (SeesPrompt("makehoney") || SeesPrompt("collectpollen"))
        return "own"
    if !AnyPrompt()
        return ""
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 40 "|420|75"), text := ""
    try for line in OcrLines(bmp, 0)
        text .= line.text " "
    Gdip_DisposeImage(bmp)
    return PromptWords(text)
}
AnyPrompt() => PromptBlue() >= 20 || SeesPrompt("e_button")
PromptWords(text) {
    if (Near(text, "Claim Hive") <= 2 && !(text ~= "i)claimed|already"))
        return "claim"
    return HiveWords(text) ? "own" : "other"
}
; "Make Honey" and "Stop Making Honey", but not the leaderboard's "You've made 479,824,149 Honey": it stood there for 6 minutes trying to sell.
HiveWords(text) => (Near(text, "Make Honey") <= 2 || Near(text, "Making Honey") <= 2) && !(text ~= "i)\bmade\b|you.?ve|\d[\d,. ]{4,}")
; Lost somewhere on the plaza: the wall of hives is big and golden, so look around for it, walk up to it and go along the hives.
HomeByWall(sure := false) {              ; sure: we just walked a known way home, so the direction is right even when fog hides the wall
    global Cam, RouteCam, ViewKnown, Here := 0
    Status("Looking for the hives"), Steer(""), LetGo()
    Zoom("zoomout"), SetTilt(20), Wait(150)
    ; We counted every turn of the camera, so normally we know which way the hives are. Only after a fresh start it has to look
    if ViewKnown {
        LookToward(0), Wait(200), RouteCam := 0
        if (!sure && WallShare() < 12)
            ViewKnown := false
    }
    knew := ViewKnown
    loop knew ? 1 : 3 {
        n := A_Index
        if (!knew && n = 1 && !FaceHives())
            return false
        if (n > 1)                      ; that wasn't straight at them, so a bit to the side
            Turn(n = 2 ? 1 : -2), Wait(200), Cam := RouteCam := 0
        Log("Walking to the wall of hives" (knew ? "" : ", direction " n))
        if WalkUp()
            return ViewKnown := true
        ; A fence, a shop or a present in between? There's always a way around, so try next to it. Closer means more wall in sight
        for side in ["d 7", "d 7", "d 7", "a 28", "a 7", "a 7"] {
            if ((share := WallShare()) >= 24 || share < 4)     ; there already, or too foggy to tell what helps
                break
            Log("Something is between me and the hives (" share "), trying " side)
            part := StrSplit(side, " "), Move(part[1], Number(part[2])), before := WallShare()
            Steer("w"), Tap("space", 60), Walk(5)
            if (WallShare() >= before + 3 && WalkUp())
                return ViewKnown := true
        }
        ; the cannon's platform looks the same as the wall from close by, so a step aside and once more
        near1 := OwnsHive() && IniRead(INI, "Hive", "slot", 0) = 1
        for side in near1 ? [5, 6, 6] : [10, 8] {
            if (A_Index > 1)
                Move("s", 3)
            Move("a", side), Steer("w")
            loop 7 {
                Walk(1.5)
                if (AtHive() && OnPad())
                    return ViewKnown := true
            }
        }
        ; now up against the wall, behind the pads. The buttons only show on them, about 4 tiles back
        Move("s", 4.2), Steer("")
        if (AtHive() || FindHive(false))
            return ViewKnown := true
    }
    return false
}

; Straight on until the picture stops changing. True: at the hive.
WalkUp() {
    last := still := 0
    loop 35 {                           ; from anywhere on the plaza. The wall keeps growing until we stand against it
        share := WallShare(), still := share >= 4 && Abs(share - last) <= 1 ? still + 1 : 0, last := share
        if (still >= 4)
            break
        Steer("w")
        if (Mod(A_Index, 2) = 0)        ; fences and presents can stand in the way
            Tap("space", 60)
        Walk(2)
        if (AtHive() && OnPad())
            return true
    }
    return false
}
; The button showed up while running or jumping past. Honey is only made standing on the pad, so stop and step back onto it.
OnPad() {
    Steer("")
    for way in ["", "s", "s", "s", "a", "d", "d", "s"] {
        if (way != "")
            Move(way, 1.3), Steer("")
        Wait(way = "" ? 700 : 350)      ; also for landing
        if AtHive()
            return true
    }
    return false
}

; Called after every reset. "" = go on as always, "again" = reset once more, "claimed" = done.
CheckClaim(n) {
    global HiveMisses
    if (n = 1)
        HiveMisses := 0
    kind := PromptKind()
    if (kind = "own" || kind = "other") {
        HiveMisses := 0, NoteHive()
        return ""
    }
    HiveMisses++
    Log("No hive prompt after a reset (" HiveMisses ")")
    ; somebody who had a hive in this game gets one more chance
    if (HiveMisses < (OwnsHive() ? 3 : 2))
        return n < 3 ? "again" : ""
    if (PollenPct() >= 1)
        throw StopRun("You don't have a hive yet, and there's pollen in your bag. Walk to a free hive and press Start. I'll claim it for you")
    if !FaceHives() {
        Snapshot("no-hive-wall")
        return ""
    }
    Status("Looking for a free hive")
    if ClaimHive()
        return "claimed"
    Snapshot("no-free-hive")
    if (n < 3)
        return "again"
    throw StopRun("I couldn't find a free hive. I tried all six. Claim one yourself or join another server, then press Start")
}

; How much of the picture above the ground is hive wall (0 to 100)? Fields stay under 10, the wall is 25 and up.
WallShare() {
    UpdateWindow()
    w := windowWidth * 3 // 5, h := windowHeight * 31 // 100, hits := 0
    bmp := Grab(windowX + windowWidth // 5 "|" windowY + windowHeight * 14 // 100 "|" w "|" h)
    loop 20 {
        y := Round((A_Index - 0.5) * h / 20)
        loop 40 {
            v := Rgb(Gdip_GetPixel(bmp, Round((A_Index - 0.5) * w / 40), y) & 0xFFFFFF), big := v[1], range := big - v[3]
            ; a strong yellow gold, in the sun, the shade or at night
            if (big > 50 && v[1] > v[2] && v[2] > v[3] && range > big * 0.55 && v[2] - v[3] > range * 0.63 && v[2] - v[3] < range * 0.88)
                hits++
        }
    }
    Gdip_DisposeImage(bmp)
    return Round(hits / 8)
}
; Turns to the hives, from the spawn. The camera can point anywhere, so look all around first.
FaceHives() {
    global Cam, RouteCam
    scores := [], line := ""
    loop 8 {
        Wait(200), scores.Push(WallShare()), line .= " " scores[A_Index]
        Turn(1)
    }
    best := PickWall(scores)
    Log("Hive wall by direction:" line " -> " best)
    if !best
        return false
    Turn(best > 5 ? best - 9 : best - 1)
    Cam := RouteCam := 0
    return true
}
; Right after a reset you always look straight at your own hive (every reset in the logs, and Natro Macro checks that way first too). So that's
; the fourth look, and the other ones only count when there's hardly any wall there. January 1, hive 1: the cannon's side threw the middle off
SpawnWall(scores) => Max(scores*) >= 18 && scores[4] >= Max(scores*) * 0.5 ? 4 : 0
PickWall(scores, likely := 0) {         ; the middle of the wall, or 0 when this isn't the wall. likely: this one unless it clearly isn't
    most := Max(scores*), best := 0, bestScore := -1
    if (most < 18)
        return 0
    if (likely && scores[likely] >= most * 0.6 && scores[Mod(likely + 3, 8) + 1] < scores[likely] / 2 + 3)
        return likely
    ; The brightest direction can be along the wall instead of at it. The middle of all directions that show it is straight ahead
    loop 8 {
        i := A_Index, long1 := 0
        while (long1 < 8 && scores[Mod(i + long1 - 1, 8) + 1] >= Max(12, most * 0.3))
            long1++
        if (long1 = 0 || long1 = 8 || scores[Mod(i + 6, 8) + 1] >= Max(12, most * 0.3))      ; only where it starts
            continue
        mid := i + (long1 - 1) / 2, sum := 0
        loop long1
            sum += scores[Mod(i + A_Index - 2, 8) + 1]
        if (sum <= bestScore)
            continue
        one := Mod(Floor(mid) - 1, 8) + 1, two := Mod(Ceil(mid) - 1, 8) + 1
        best := scores[one] >= scores[two] ? one : two, bestScore := sum
    }
    return best && scores[Mod(best + 3, 8) + 1] < scores[best] / 2 + 3 ? best : 0
}

; From the spawn to hive 1, then along the others and back, reading every prompt on the way.
ClaimHive() {
    CloseFriendNote()
    Move("d", 4), Move("wd", 20), Steer("")
    Wait(500)
    if TryHive(1)
        return true
    at := 0                             ; tiles left of hive 1
    for way in ["a", "d"] {
        blind := 0, dir := way = "a" ? 1 : -1, gone := 0, end := way = "a" ? 5 * HIVE_GAP + 5 : at + 3
        if (PromptKind() = "other")
            blind := 5                  ; still on somebody's hive
        while (gone < end) {
            Steer(way), Walk(0.5), gone += 0.5, at += 0.5 * dir
            if (gone < blind || !AnyPrompt())
                continue
            Walk(1), gone += 1, at += dir       ; well onto it
            Steer(""), Wait(350)
            back := 0
            while (!AnyPrompt() && back < 4) {  ; ran past it
                Move(way = "a" ? "d" : "a", 1.2), Steer(""), Wait(300)
                back++, gone -= 1.2, at -= 1.2 * dir
            }
            if TryHive(SlotAt(at + dir))
                return true
            blind := gone + 7           ; taken, on to the next one
        }
        Steer(""), CloseFriendNote()
    }
    return false
}
SlotAt(tiles) => Max(1, Min(6, Round(tiles / HIVE_GAP) + 1))

; Standing at a hive: claim it if it's free. True once it's yours.
TryHive(slot) {
    kind := PromptKind()
    if (kind = "own") {                 ; so there was one after all
        NoteHive(slot), Log("This is your hive already" (slot ? ": " slot : ""))
        FaceFields(slot > 0)
        return true
    }
    if (kind != "claim") {
        Log("Hive " slot (kind = "" ? ": nothing here" : " is taken"))
        return false
    }
    Status(slot ? "Claiming hive " slot : "Claiming this hive")
    Tap("e", 100)
    t0 := A_TickCount, pressed := 1, kind := ""
    while (A_TickCount - t0 < 5000) {
        Wait(250), kind := PromptKind()
        if (kind = "own")
            break
        if (kind = "claim" && A_TickCount - t0 > 2000 && pressed < 2)
            Tap("e", 100), pressed++
    }
    if (kind != "own" && kind != "other") {      ; somebody was faster
        Log("Hive " slot " didn't become mine")
        return false
    }
    ForgetHive(), NoteHive(slot)        ; the old way to the ramp was from another hive
    Tell(slot ? "Claimed hive " slot "!" : "Claimed this hive!")
    FaceFields(slot > 0)
    return true
}
; Your back to the hive, like after a reset.
FaceFields(sure) {
    if sure                             ; we turned to the hives ourselves, so we know the way. Measuring again was one notch off sometimes
        LookToward(4)
    else
        FaceAway()
}
; Pressed Start with pollen, so no resets. At a free hive it can still claim that one and sell.
ClaimHere() {
    if (OwnsHive() || PromptKind() != "claim" || !TryHive(0))
        return false
    if (Convert() && PollenPct() < 1)
        ResetToHive()                   ; gives a sure view of the fields
    return true
}
; Joining friends make a dark message that covers the prompt. A click puts it away.
CloseFriendNote() {
    static marks := 0
    if !marks {
        marks := []
        for color in [0xff393B3D, 0xff272930]
            marks.Push(bmp := Gdip_CreateBitmap(100, 4)), gfx := Gdip_GraphicsFromImage(bmp), Gdip_GraphicsClear(gfx, color), Gdip_DeleteGraphics(gfx)
    }
    UpdateWindow()
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY "|400|125"), found := false
    for mark in marks
        found := found || Gdip_ImageSearch(bmp, mark, , , , , , 6) = 1
    Gdip_DisposeImage(bmp)
    if !found
        return
    PointAt(windowWidth // 2 - 3, 24)
    Click
    PointAt(350, offsetY + 100), Wait(500)
}

; ---------------------------------------------------------------- which hive is yours
; Remembered for this server only. Joining another one keeps the same window, and then the old number sent us to somebody else's hive.
GameId() {
    hwnd := WinExist(S["Target"])
    return hwnd ? WinGetPID(hwnd) "-" hwnd "-" ServerId() : ""
}
; Roblox writes down every server it joins in its own log. We only read the last one's name.
global FullServer := ""                 ; the whole name, for joining the same one again
ServerId() {
    global FullServer
    static id := "", file := "", at := 0, looked := -99999
    if (A_TickCount - looked < 10000)
        return id
    looked := A_TickCount
    try {
        newest := "", when := ""
        loop files EnvGet("LOCALAPPDATA") "\Roblox\logs\*Player*.log"
            if (!InStr(A_LoopFileName, "CrashHandler") && RegExMatch(A_LoopFileName, "_(\d{8}T\d{6})Z_", &m) && StrCompare(m[1], when) > 0)     ; Windows is late with the time a file was changed, the name isn't
                when := m[1], newest := A_LoopFileFullPath
        if (newest = "")
            return id
        if (newest != file)
            file := newest, at := 0
        log1 := FileOpen(file, "r", "UTF-8-RAW")
        if (log1.Length > at) {
            log1.Pos := Max(0, at - 200), text := log1.Read(), at := log1.Length, pos := 1     ; only what's new, and a bit of overlap
            while (pos := RegExMatch(text, "Joining game '([\w-]{8,})'", &m, pos))
                pos += StrLen(m[0]), id := SubStr(m[1], 1, 13), FullServer := m[1]
        }
        log1.Close()
    }
    return id
}
OwnsHive() => GameId() != "" && IniRead(INI, "Hive", "mine", "") = GameId()
NoteHive(slot := 0) {
    static last := ""
    id := GameId()
    if (!slot && last = id && OwnsHive())
        return
    if (slot || !OwnsHive())
        IniWrite slot, INI, "Hive", "slot"
    IniWrite id, INI, "Hive", "mine"
    last := id
}
; Your hive's number, 1 is next to the ramp, 0 when we don't know. Counted while standing at it is best, the measured way to the ramp
; comes up short when something bumped us on the way.
HiveSlot() {
    n := OwnsHive() ? IniRead(INI, "Hive", "slot", 0) : 0
    if (IsInteger(n) && n >= 1 && n <= 6)
        return Integer(n)
    return HiveTiles > 0 ? SlotAt(HiveTiles + 4 - HIVE_GAP) : 0
}
; Walking left from the ramp, already heading that way: go straight past the hives that aren't yours.
; Returns how many tiles that was. It stops a whole hive early, in case the number is one off.
SkipHives(home) {
    n := HiveSlot()
    if (!n || home.Length < 2 || home[home.Length] != "s 2.7" || !(home[home.Length - 1] ~= "^d \d"))
        return 0                        ; only routes that end against the ramp
    tiles := HIVE_GAP * (n - 1) - 4
    if (tiles < 3)
        return 0
    Walk(tiles)
    return tiles
}
