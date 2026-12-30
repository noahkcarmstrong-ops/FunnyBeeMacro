; Claims a hive when you just joined a server and don't have one yet.
; Everybody with a hive respawns on it, and its prompt shows right away. So a respawn without any prompt
; means there's no hive. One can be lag, so it takes two in a row, and then the wall of hives has to be
; in sight too. From the spawn it walks to hive 1 (next to the ramp) and along all six until the game says
; "Claim Hive". It only ever presses E on those words. Route, distances and images from Natro Macro (GPL v3).
global HIVE_GAP := 9.2                  ; tiles from one hive to the next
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
    return Near(text, "Make Honey") <= 3 || Near(text, "Making Honey") <= 3 ? "own" : "other"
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
PickWall(scores) {                      ; the middle of the wall, or 0 when this isn't the wall
    best := 1, bestScore := -1
    loop 8 {
        score := scores[A_Index] * 2 + scores[Mod(A_Index, 8) + 1] + scores[Mod(A_Index + 6, 8) + 1]
        if (score > bestScore)
            best := A_Index, bestScore := score
    }
    return scores[best] >= 18 && scores[Mod(best + 3, 8) + 1] < scores[best] / 2 ? best : 0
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
            blind := gone + 5           ; taken, on to the next one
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
    if (!FaceAway() && sure)            ; we turned to the hives ourselves, so we know the way
        LookToward(4)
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
; Remembered until Roblox restarts. If it's wrong, everything still works, just a bit slower.
GameId() {
    hwnd := WinExist(S["Target"])
    return hwnd ? WinGetPID(hwnd) "-" hwnd : ""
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
; Your hive's number, 1 is next to the ramp, 0 when we don't know. The measured way to the ramp is the best clue.
HiveSlot() {
    if (HiveTiles > 0)
        return SlotAt(HiveTiles + 4 - HIVE_GAP)
    n := OwnsHive() ? IniRead(INI, "Hive", "slot", 0) : 0
    return IsInteger(n) && n >= 1 && n <= 6 ? Integer(n) : 0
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
