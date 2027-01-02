; The ways home from version 0.47. They go the long way but push into walls, and a wall puts you back in the right spot. The ones in
; Map.ahk are shorter, straight across. Only real trips decide which one a zone uses (Noah's rule: never swap one that works for one that's
; only calculated). [Test] ways=old or new in settings.ini picks one for a test.
global OLDHOMES := Map(
    "Sunflower", ["turn -2", "d 13.5", "w 45", "s 2.25", "wa 25", "w 13.5", "s 1.5", "d 10", "s 2.7"],
    "Dandelion", ["turn 2", "w 13.5", "d 42", "w 28", "s 1.5", "d 35", "s 2.7"],
    "Mushroom", ["w 13.5", "a 27", "turn -4", "a 11.5", "w 72", "s 1.5", "d 35", "s 2.7"],
    "Blue Flower", ["d 18", "a 8", "w 75", "d 10", "s 4", "a 3", "turn 2", "portal", "d 5", "a 2", "sa 5", "a 22", "d 3", "s 8", "a 10", "d 10", "w 5", "s 4"],
    "Clover", ["w 18", "d 36", "s 4.5", "d 50.5", "w 36", "s 1.5", "d 35", "s 2.7"],
    "Strawberry", ["turn -2", "s 12", "sa 15", "a 18", "w 15", "a 6", "w 95", "s 1.5", "d 35", "s 2.7"],
    "Spider", ["w 22.5", "a 27", "turn -4", "w 64", "wd 5.5", "w 36", "s 1.5", "d 35", "s 2.7"],
    "Bamboo", ["a 15", "w 25", "d 7", "s 5", "d 15", "w 3", "d 17", "a 8", "d 8", "w 64", "d 10", "s 4", "a 3", "turn 2", "portal", "d 5", "a 2", "sa 5", "a 22", "d 3", "s 8", "a 10", "d 10", "w 5", "s 4"],
    "Pineapple", ["w 18", "d 31.5", "a 4", "s 10", "d 4", "turn -4", "w 60", "s 5.5", "d 10", "jump 50", "d 4", "wait 1100", "portal", "wait 1500", "w 34", "s 1.5", "d 35", "s 2.7"],
    "Stump", ["d 40.5", "turn 2", "d 22.5", "s 22.5", "d 13", "w 40.5", "s 5.5", "d 10", "jump 50", "d 4", "wait 1100", "portal", "wait 1500", "w 34", "s 1.5", "d 35", "s 2.7"],
    "Cactus", ["s 8", "sa 10", "s 14.5", "a 28", "w 36", "d 3", "w 4", "a 4", "w 27", "wa 2.75", "w 90", "s 1.5", "d 35", "s 2.7"],
    "Pumpkin", ["d 9", "turn -4", "s 9", "down s", "down a", "go 14", "jump 200", "go 14", "up s", "up a", "w 36", "wd 4.5", "wa 4.5", "w 27", "wa 3", "w 85.5", "s 1.5", "d 35", "s 2.7"],
    "Pine Tree", ["w 31", "d 95", "turn -4", "w 20", "wa 3", "w 18", "wd 6", "d 10", "a 2", "down w", "go 6", "jump 200", "go 145", "up w", "s 1.5", "floor", "red d 40,s 6,d 9,w 22", "snow s 4.5,d 40,w 11,d 70", "w 10", "d 70", "w 50", "a 7", "w 14", "a 8", "w 20", "s 1.5", "d 35", "s 2.7"],
    "Rose", ["w 12", "a 20", "d 8", "turn -2", "a 35", "w 41", "a 9", "w 28", "a 7", "w 14", "a 8", "w 20", "s 1.5", "d 35", "s 2.7"],
    "Mountain Top", ["s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "wd 36", "w 100", "d 32", "w 37", "s 1.5", "d 35", "s 2.7"],
    "Coconut", ["d 20.25", "down s", "go 22.5", "jump 50", "go 31.5", "up s", "a 33.75", "w 13.5", "s 1.5", "d 10", "s 2.7"],
    "Pepper", ["d 42", "turn -4", "w 45", "a 50", "w 49", "turn 2", "w 13.5", "s 1.5", "d 10", "s 2.7"]
)
global OLDWAY := ["Pine Tree"]          ; these still use the old one
UsesOld(field) {
    want := TestWays()
    if (want = "blue" && BLUEWAYS.Has(field))
        return false
    if (want = "old" || want = "new")
        return want = "old"
    for f in OLDWAY
        if (f = field)
            return true
    return false
}
TestWays() => IniRead(INI, "Test", "ways", "")
HomeWay(field) => UsesBlue(field) ? BLUEWAYS[field] : UsesOld(field) ? OLDHOMES[field] : HOMES[field]
; With the blue cannon, for the zones on its level. Into the corridor, along its left wall into the corner at the cannon's platform (that
; takes out every mistake made before), up, and on until the button shows. Then it flies to the hives, and those are 50 tiles wide
global BLUEWAY := ["Pine Tree", "Sunflower", "Dandelion", "Mushroom", "Blue Flower", "Clover", "Strawberry", "Spider", "Bamboo", "Mountain Top", "Rose", "Cactus", "Pumpkin", "Pineapple", "Stump"]      ; all came home in the real game on Jan 1
global BLUEWAYS := Map(
    "Pine Tree", ["turn -4", "w 10", "wa 7", "w 21", "slide wa 22", "hopto w 4", "blue", "hive 2"],
    ; Cactus and Pumpkin: through the gate, off the top of the ramp with the glider, past the fence
    ; off the ledge into Sunflower, through the gap in the fence
    "Sunflower", ["turn -2", "d 2", "w 26", "wa 15", "hive 1"],
    ; these end up at the wall too, and then along the hives until the button shows. Running to the ramp first and counting back from there went
    ; wrong as soon as something bumped it on the way
    "Dandelion", ["turn 2", "a 1", "w 28", "hive 5"],
    "Mushroom", ["turn -4", "w 6.1", "wd 8", "w 46", "hive 3"],
    "Blue Flower", ["turn 2", "d 17.5", "wd 30", "d 12", "wd 25", "w 24", "hive 2"],
    "Clover", ["turn 0", "d 51.5", "wd 30", "w 20", "hive 3"],
    "Strawberry", ["turn -2", "wa 9.2", "a 14.9", "w 50", "wd 12", "w 24", "hive 2"],
    "Spider", ["turn -4", "wd 25", "w 26.2", "w 44", "hive 3"],
    "Bamboo", ["turn 2", "d 15.5", "wd 26.1", "w 19.9", "wd 46.5", "w 20", "hive 2"],
    "Mountain Top", ["turn 0", "a 2.5", "w 24.8", "wd 29.8", "w 26.8", "wd 48.4", "w 20", "hive 2"],
    "Rose", ["turn -2", "w 7.5", "a 27", "w 29", "wa 15", "hive 1"],
    "Cactus", ["turn 0", "d 11.5", "w 12", "fly w 2600", "steer wa 300", "w 36", "wa 13", "hive 1"],
    "Pumpkin", ["turn -4", "wd 17", "w 20", "fly w 2600", "steer wa 300", "w 36", "wa 13", "hive 1"],
    ; the yellow one: up the ramp, along its left wall into the corner, back along that wall, against the roof with the cannon and up
    "Pineapple", ["turn -4", "wa 22", "w 25", "slide wa 26", "s 5.5", "slide d 14", "hopto d 4.5", "yellow", "hive 4"],
    "Stump", ["turn 2", "wd 12", "d 18.5", "w 23", "slide wa 26", "s 5.5", "slide d 14", "hopto d 4.5", "yellow", "hive 4"]
)
UsesBlue(field) {
    if (!BLUEWAYS.Has(field) || S["Glider"] != "Glider")
        return false
    if ((want := TestWays()) != "")
        return want = "blue"
    for f in BLUEWAY
        if (f = field)
            return true
    return false
}
; Just landed in front of the hives, at about this one. Up to the wall, back onto the pad, and there's the button. Another hive is yours? All
; of them are 9 tiles apart, so straight over to that one
HiveFrom(at) {
    if !UpToWall() {                    ; hooked on a fence or a statue on the way? Dandelion's fence holds on to you. Back, past it on the right, and once more
        Log("Something is in the way, going around it"), Move("s", 6), Move("d", 8), Move("w", 22), Steer("")
        if !UpToWall()
            return false
    }
    Move("s", 5), Steer(""), Wait(200)
    if AtHive()
        return true
    ; The flight can land half a hive further left or right. So don't count on the distance: run that way until the button shows, and when it
    ; doesn't, go back over the whole stretch slowly. It once stood right between two hives, looked 3 tiles around and then wandered off
    n := OwnsHive() ? IniRead(INI, "Hive", "slot", 0) : 0, known := IsInteger(n) && n >= 1 && n <= 6, way := known && Integer(n) > at ? "a" : "d", far := known ? Abs(n - at) * HIVE_GAP : 0
    if !known
        return SearchHives(at)
    back := way = "a" ? "d" : "a"
    if (known && n = at)
        far := 4
    ; We know which one is yours, so straight past everybody else's without a look, and only search where yours has to be
    skip := known ? Max(0, far - 7) : 0
    if skip
        Move(way, skip)
    ; Short steps from here: with Haste and a bear it ran past the button before the game even showed it. Close by first, then further out.
    ; Never far to the right at once, behind hive 1 is the ramp
    for pass in [[way, far - skip + 7, 2], [back, 18, 2], "wall", [way, 24, 2], [back, 40, 1.5], "wall", ["d", 55, 2], ["a", 58, 2]] {
        if !IsObject(pass) {            ; nothing. Maybe it stood behind the sign in front of the hives, or in a gap. So up to the wall again
            if !UpToWall()
                return false
            Move("s", 5), Steer("")
        } else if SeekPad(pass*)
            return true
    }
    Log("Landed by the hives, but no button"), Snapshot("no-pad")
    return false                        ; no walking around: GoHome knows what to do when it's lost
}
; You claimed it yourself, so nobody told us which one it is. Where it was last time, or where the ramp says, comes first, and then every hive
; on both sides. It once only looked to the left, with yours right next to it on the right, and threw a full bag away
global HiveHint := {id: "", n: 0, sure: 0}
SearchHives(at) {
    n := HiveHint.id = GameId() ? HiveHint.n : 0
    left := (6 - at) * HIVE_GAP + 8, right := (at - 1) * HIVE_GAP + 8       ; to both ends, and a bit for a landing that's off
    move1 := n ? (WorldKnown && Abs(WX - HiveX(at)) < 14 ? HiveX(n) - WX : (at - n) * HIVE_GAP) : 0
    way := move1 > 0 || !n && at > 3 ? "d" : "a", far := n ? Abs(move1) + 6 : 9, back := way = "a" ? "d" : "a"
    Log("I don't know which hive is yours. " (n ? "It should be number " n ", so there first" : "Looking at all of them, the closest first"))
    for pass in [[way, far], [back, far + (back = "d" ? right : left)], "wall", [way, left + right], "wall", [back, left + right + 6]] {
        if !IsObject(pass) {
            if !UpToWall()
                return false
            Move("s", 5), Steer("")
        } else if SeekPad(pass[1], pass[2], 2) {
            FoundHive(WorldKnown ? SlotAt(HIVE_X - WX) : 0)
            return true
        }
    }
    Log("Looked at all the hives, but no button"), Snapshot("no-pad")
    return false
}
; Found it about here. Twice the same and it's sure, then it never has to look again
FoundHive(n) {
    global HiveHint
    if !n
        return
    same := HiveHint.id = GameId() && HiveHint.n = n
    HiveHint := {id: GameId(), n: n, sure: same ? HiveHint.sure + 1 : 1}
    Log("Found your hive, by the map it's number " n)
    if (HiveHint.sure >= 2 && OwnsHive())
        NoteHive(n), Log("Your hive is number " n ", it was there twice")
}
; Along the hives until your own button shows. Small steps run on, big ones stop every time to give the button a moment
SeekPad(way, far, step) {
    gone := 0
    while (gone < far) {
        if (step < 1)
            Steer(way), Walk(step)
        else
            Move(way, step), Steer(""), Wait(step < 2 ? 260 : 190)
        gone += step
        blue := PromptBlue() >= 20, red := MakingHoney()
        if (!blue && !red)
            continue
        Steer(""), Wait(250)
        if AtHive()
            return true
        if (blue && PromptBlue() < 20) {        ; a button that's gone again: ran a little past it
            loop 5 {
                Move(way = "a" ? "d" : "a", 1.3), Steer(""), Wait(220)
                if AtHive()
                    return true
            }
        }
        ; Somebody else's: "Send a trade request", or the red "has Disabled Trade Requests". It hangs around your friend, and he can stand right
        ; next to your hive. So go on in small steps and look for your own button at every one
        on := 0
        while ((PromptBlue() >= 20 || MakingHoney()) && on < 9) {
            Move(way, 1.3), Steer(""), Wait(200), on += 1.3
            if (SeesPrompt("makehoney") || PromptBlue() >= 20 && AtHive())
                return true
        }
        gone += on
    }
    Steer("")
    return false
}
; On the cannon's platform: on to the button, fire, open the glider right away and hold forward until it lands by the hives
ShotHome(color) {
    found := false
    for way in color = "blue" ? ["", "wa 1.2", "wa 1.2", "wa 1.2", "wa 1.2", "wa 1.2", "w 1.5", "s 3", "d 1.5", "s 1.5", "d 1.5", "w 3", "w 1.5"]
        : ["", "d 1.2", "d 1.2", "s 1.2", "a 1.2", "a 1.2", "a 1.2", "w 2.4", "d 1.2", "d 1.2", "d 1.2"] {
        if (way != "")
            part := StrSplit(way, " "), Steer(part[1]), Walk(Number(part[2])), Steer("")
        else
            Steer("")
        Wait(120)
        if (PromptBlue() >= 20 && (found := true))
            break
    }
    if !found
        return (Log("Didn't find the " color " cannon's button"), Snapshot("no-" color "-cannon"), false)
    Wait(150)                           ; a moment further onto it, so it's still there when E goes down
    if Tour.list.Length
        Log("Cannon, the button says: " SubStr(PromptText(), 1, 60)), Snapshot(color "-cannon")
    wait1 := Integer(IniRead(INI, "Test", color, "350")), air := Integer(IniRead(INI, "Test", "air", "5200"))
    if !(t0 := FireCannon())
        return (Log("The " color " cannon didn't fire, 5 times"), Snapshot("no-" color "-cannon"), false)
    Steer(color = "blue" ? "w" : "wd")  ; the yellow one stands further to the left
    while (Clock() - t0 < wait1)
        Guard(), Sleep(1)
    KeyDown("space"), Sleep(1), KeyUp("space"), Sleep(1), KeyDown("space"), Sleep(1), KeyUp("space")
    shots := 0
    while (Clock() - t0 < air) {
        Guard(), Sleep(5)
        if (Tour.list.Length && Clock() - t0 > 900 * (shots + 1))
            shots++, Snapshot(color "-air-" shots)
    }
    Steer("")
    return true
}
; E on the cannon, standing still. Fired means the button is gone right after, because standing still it can't go away by itself. It once jumped and
; glided without looking, and the cannon hadn't fired: then it just hopped over it with a full bag. Returns when it fired, or 0
FireCannon() {
    for step in ["", "", "w 0.5", "s 1", "w 0.5"] {
        if (step != "")
            part := StrSplit(step, " "), Move(part[1], Number(part[2])), Steer(""), Wait(200)
        if (PromptBlue() < 20) {        ; landed next to it after all: a bit around until it's back
            for back in ["w 0.6", "s 1.2", "w 0.6", "a 0.6", "d 1.2", "a 0.6", "wa 0.6", "sd 1.2", "wa 0.6", "wd 0.6", "sa 1.2", "wd 0.6"]
                if (PromptBlue() < 20)
                    part := StrSplit(back, " "), Move(part[1], Number(part[2])), Steer(""), Wait(180)
            if (PromptBlue() < 20)
                continue
        }
        Steer(""), t0 := Clock(), KeyDown("e")
        while (Clock() - t0 < 100)
            Guard(), Sleep(1)
        KeyUp("e"), gone := 0
        while (Clock() - t0 < 700) {
            Guard()
            if (PromptBlue() >= 20)
                gone := 0
            else if !gone
                gone := Clock()
            else if (Clock() - gone >= 90)      ; gone for good. One or two odd looks don't count
                return t0
            Sleep 1
        }
        Log("The cannon didn't fire, pressing E again")
    }
    return 0
}
; The last steps it took, so after a miss the log shows exactly where it went wrong
global Steps := []
NoteStep(step) {
    if WorldKnown
        TripPath.Push([WX, WZ])
    Steps.Push(FormatTime(, "HH:mm:ss") " " step " | map " Round(WX) "," Round(WZ) " | speed " Round(LastSpeed, 1) " x" Round(SpeedFixes[OnBear], 2) (OnBear ? " bear" : ""))
    if (Steps.Length > 40)
        Steps.RemoveAt(1)
}
TellSteps() {
    global Steps
    for s in Steps
        Log("  way: " s)
    Steps := []
}
global LOSTBAG := "Lost with pollen in your bag. I stopped so you don't lose it. Walk home and sell, then press Start"
