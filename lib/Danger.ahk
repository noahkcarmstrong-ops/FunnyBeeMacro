; Staying alive. Every look at the field also looks for mobs (the HP bar over their head tells where
; they are and how far) and at your own health bar in the top right corner. If something gets close,
; it hops: mobs freeze and don't hit you while you keep jumping, as long as your bees were already fighting them
; (the Bee Swarm wiki, Mobs). So it just goes on farming, and only steps around what stands right in front of it.
; It never resets to get away.
global Hopping := 0, HopEnd := 0
; Bosses that hopping doesn't stop (the Bee Swarm wiki, Mobs). Vicious Bee's spikes and Windy Bee's tornados come from the ground,
; the bears and beetles kill with one hit. There's nothing to win here, so it leaves, sells and farms somewhere else for a while.
; Reading the name over the health bar is an idea from Aurex (fenixJK, GPL-3.0).
global DEADLY := ["Vicious Bee", "Windy Bee", "King Beetle", "Tunnel Bear", "Commando Chick", "Cave Monster"]
global NORMAL := ["Ladybug", "Rhino Beetle", "Mantis", "Spider", "Scorpion", "Werewolf", "Aphid", "Fire Ant"]
global BIG := ["Mondo Chick", "Coconut Crab", "Stump Snail"]        ; it farms around these
global Fleeing := 0, Blooms := [], Placed := [], Sprinkled := {field: "", kind: "", at: 0, spots: []}      ; Placed: sprinklers standing here. Sprinkled: where they are, see KeptSprinklers
; Who is that? Reads the name once for every new mob, and only when standing still or braked: reading takes a moment.
NameFoes() {
    static broken := 0
    if broken                           ; an extra like this may never stop the farming
        return
    try ReadNames()
    catch StopRun as e
        throw e
    catch Error as e
        broken := 1, LogError(e)
}
ReadNames() {
    static last := 0
    if (A_TickCount - last < 500)
        return
    for foe in Foes {
        if (foe.ghost || foe.name != "" || foe.asked >= 5 || foe.seen < 2 || !foe.bar)
            continue
        last := A_TickCount, foe.asked++
        UpdateWindow()
        w := foe.bar[3] - foe.bar[1] + 1, h := Max(16, w // 4), x := Max(0, foe.bar[1] - w // 3), y := Max(0, foe.bar[2] - h - 4)
        wide := Min(windowWidth - x, w * 5 // 3), bmp := Grab(windowX + x "|" windowY + y "|" wide "|" h + 4), text := ""
        large := Gdip_CreateBitmap(wide * 3, (h + 4) * 3), gfx := Gdip_GraphicsFromImage(large)       ; the letters are tiny
        Gdip_SetInterpolationMode(gfx, 7), Gdip_DrawImage(gfx, bmp, 0, 0, wide * 3, (h + 4) * 3, 0, 0, wide, h + 4), Gdip_DeleteGraphics(gfx)
        try for line in OcrLines(large, foe.asked = 2 ? 100 : 0)
            text .= line.text " "
        Gdip_DisposeImage(large), Gdip_DisposeImage(bmp)
        ; the name that fits best, and it has to fit well: Rhino Beetle and King Beetle are only a few letters apart
        best := 99
        for list1 in [NORMAL, DEADLY, BIG]
            for name in list1
                if ((off := Near(text, name)) <= (StrLen(name) > 9 ? 2 : 1) && off < best)
                    best := off, foe.name := name, foe.boss := list1 != NORMAL
        if (Near(text, "Puffshroom") <= 3 || Near(text, "Planter") <= 1 || Near(text, "Sprout") <= 1 || Near(text, "Bloom") <= (InStr(text, "/") || InStr(text, "150") ? 2 : 1)) {       ; things with a bar that do nothing to you
            Blooms.Push({x: foe.x, y: foe.y, at: A_TickCount}), foe.seen := -99
            Log("Harmless (" Trim(text) ")")
            return
        }
        if (S["Debug"] && foe.name = "")
            Log("Can't read who that is: " Trim(text))
        if (foe.name != "")
            Log("That's a " foe.name " (" Trim(text) ")")
        for name in DEADLY
            if (foe.name = name && S["Deadly"] = "Leave")
                Flee(name, 300000)
        return
    }
}
HasValue(list, what) {
    for v in list
        if (v = what)
            return true
    return false
}
; Leave this field now. Farm() sees it, walks home and sells, and FieldNow() picks a quiet field until it's over.
Flee(why, ms) {
    global Fleeing
    if (Fleeing || !Here || Stat.field = SAFE_FIELD)
        return
    Fleeing := A_TickCount, AvoidUntil[Stat.field] := A_TickCount + ms
    Tell(why "! Leaving " Stat.field " for a few minutes."), Snapshot("flee")
}
; Called while walking and after every look, so it has to be quick.
HopTick() {
    global Hopping, HopEnd, HopAt, HopDown
    static near := 0, nearTime := 0, gone := 0
    now := A_TickCount
    static pic := 0
    if (Tour.list.Length && Here && Running && now - pic > 25000)
        pic := now, Snapshot("esp-" StrReplace(Stat.field, " ")), Log("Outline at " Round(PosX, 2) ", " Round(PosY, 2) ", locked " (now - GridAt) " ms ago, fit " Round(GridFit) ", camera " Round(CamFar, 1))
    if (!Here || !Running) {
        HopOff(), near := 0
        return
    }
    if (S["Mobs"] = "Ignore" || Stat.field = "Stump")      ; only the Stump Snail lives there. He's slow and far too strong to hop around: just stay away from him
        return (HopOff(), near := 0)
    close := now - HurtTime < 2500
    for foe in Foes
        if (!foe.ghost && (foe.seen >= 2 || Hopping) && Sqrt((foe.x - PosX) ** 2 + (foe.y - PosY) ** 2) < (Hopping ? 17 : 9))
            close := true
    if close
        gone := now, near := near || now
    else if (now - gone > 1500)
        near := 0
    if Hopping {                        ; one press for every hop, so we always know how high we are right now
        if (HopDown && now - HopDown > 110)
            KeyUp("space"), HopDown := 0
        if (!HopDown && NowMs() - HopAt > (HOP_TIME + HOP_LAG) * 1000 + 90)
            KeyDown("space"), HopDown := now, HopAt := NowMs()
    }
    ; The bees have to see it as a danger first, so not the moment it shows up. Once hit there's no reason to wait.
    if (near && !Hopping && now - HopEnd > 700 && (now - near > 900 || now - HurtTime < 1500))
        Hopping := now, Log("Mobs! Hopping, so they can't hit me")
    else if (Hopping && !near)
        HopOff(), Log("Mobs are gone, " Round(Health * 100) "% health")
    else if (Hopping && now - Hopping > 20000)      ; a short stop, in case the bees lost interest
        HopOff()
}
HopOff() {
    global Hopping, HopEnd, HopDown := 0
    if Hopping
        Hopping := 0, HopEnd := A_TickCount, KeyUp("space")
}
; How many tiles off the ground at that moment? The camera goes up with you, so everything on the ground looks farther away.
; Measured in the real game with jump power 80: 0.82 s in the air and 5.2 tiles higher at the top. Roblox: time = power / 98, height grows with its square.
global HopAt := -99999, HopDown := 0, HOP_LAG := -0.04, JumpPower := Number(IniRead(A_ScriptDir "\settings.ini", "Speed", "jump", 80))
global HOP_TIME := JumpPower / 98.1, HOP_TOP := JumpPower ** 2 * 0.000812
SetJump(power) {
    global JumpPower := power, HOP_TIME := power / 98.1, HOP_TOP := power ** 2 * 0.000812
    IniWrite power, INI, "Speed", "jump"
}
HopHeight(at) {
    s := ((at - HopAt) / 1000 - HOP_LAG) / HOP_TIME
    return s <= 0 || s >= 1 ? 0 : 4 * HOP_TOP * s * (1 - s)
}
global Foes := [], Health := 1, HurtTime := 0, MobCode := 0, SprinklersDue := false, FoeTime := 0, MondoUntil := 0

; Called by LookAround with the picture it already has, so this costs next to nothing.
LookForMobs(scan0, stride) {
    global Foes, Health, HurtTime, FoeTime
    static found := Buffer(16 * 12), hpNow := Buffer(4)
    if !MobCode
        LoadMobCode()
    n := DllCall(MobCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight, "int", offsetY, "ptr", found, "int", 12, "ptr", hpNow, "int")
    now := A_TickCount, old := Foes, seen := []
    loop n {
        o := (A_Index - 1) * 16, x1 := NumGet(found, o, "int"), x2 := NumGet(found, o + 4, "int"), y := NumGet(found, o + 8, "int")
        z := 12.6 * 140 * windowHeight / 1009 / (x2 - x1 + 1)       ; how far from the camera, in tiles
        side := ((x1 + x2) / 2 - windowWidth / 2) / Lens.f * z
        ahead := z * (Lens.c + (windowHeight / 2 - y) / Lens.f * Lens.s) - Lens.back
        bloom := false
        for b in Blooms
            bloom := bloom || now - b.at < 180000 && Abs(b.x - PosX - side) < 3 && Abs(b.y - PosY - ahead) < 3
        if bloom
            continue
        seen.Push({x: PosX + side, y: PosY + ahead, boss: NumGet(found, o + 12, "int") && Stat.field ~= "^(Mountain Top|Coconut|Stump|Pepper)$", last: now, ghost: false, seen: 1, name: "", asked: 0})
        seen[seen.Length].bar := [x1, y, x2]
        FoeTime := now
        if (seen[seen.Length].boss && Stat.field = "Mountain Top")
            MondoSeen()
    }
    for new1 in seen {                  ; a mob we already knew just moved, so forget its old spot
        best := 0, bestFar := 99
        for i, foe in old {
            far := Sqrt((new1.x - foe.x) ** 2 + (new1.y - foe.y) ** 2)
            if (foe.ghost || far < bestFar && far < 3 + (now - foe.last) / 1000 * 9)
                best := i, bestFar := foe.ghost ? -1 : far
        }
        if best {
            if !old[best].ghost {
                new1.seen := old[best].seen + 1, new1.name := old[best].name, new1.asked := old[best].asked
                new1.boss := new1.boss || HasValue(BIG, new1.name) || HasValue(DEADLY, new1.name)
            }
            old.RemoveAt(best)
        }
    }
    for foe in old
        foe.bar := 0
    for foe in old                      ; one that went behind the camera is still there, a little closer
        if (now - foe.last < (foe.ghost ? 900 : foe.y < PosY - 4 ? 1800 : 500))
            seen.Push(foe)
    hp := NumGet(hpNow, "int") / 1000
    if (hp < Health - 0.035) {
        HurtTime := now
        if !seen.Length                 ; hit by something we can't see: get away from this spot
            seen.Push({x: PosX, y: PosY + 0.3, boss: 0, last: now, ghost: true, seen: 2, name: "", asked: 9})
        Log("Ouch! Health " Round(hp * 100) "%")
        ; one spike takes 40 of 100 (the wiki), normal mobs here took 7 to 8. Two of those hits and it's over, so don't wait for the second
        if (Health - hp >= 0.28)
            Flee("Something hits really hard", 240000)
        else if (hp < S["LeaveAt"] / 100 || hp < 0.7 && A_TickCount - GridAt > 3000)      ; sooner when we can't see well
            Flee("Health is getting low", 120000)
    }
    Health := hp, Foes := seen
}
; Mondo Chick comes every hour and stays until quarter past at most. Only believed after a few looks.
MondoSeen() {
    global MondoUntil
    static looks := 0, last := 0
    minute := Integer(FormatTime(A_NowUTC, "m"))
    looks := A_TickCount - last < 3000 ? looks + 1 : 1, last := A_TickCount
    if (looks >= 4 && minute < 16 && A_TickCount > MondoUntil)
        MondoUntil := A_TickCount + (16 - minute) * 60000, Tell("Mondo Chick is here! Farming around him.")
}
; Mobs that are too close. The weaker you are, the more room you get.
Threats() {
    near := []
    for foe in Foes {
        if (foe.seen < 2 && !Huge(foe))  ; one look can be a flicker, a real mob is still there in the next
            continue
        side := foe.x - PosX, ahead := foe.y - PosY
        if (Sqrt(side ** 2 + ahead ** 2) < (Huge(foe) ? 9 + (1 - Health) * 4 : Hopping ? 3 : 5.2 + (1 - Health) * 6))
            near.Push({side: side, ahead: ahead, boss: Huge(foe), ghost: foe.ghost})
    }
    return near
}
; In Stump it can only be the snail, also when his name is hard to read
Huge(foe) => foe.boss || Stat.field = "Stump" && !foe.ghost
; Would this spot bring us next to a mob?
Risky(x, y) {
    if (Health < 0.35 && Foes.Length && !Hopping)
        return true
    for foe in Foes
        if (Sqrt((foe.x - x) ** 2 + (foe.y - y) ** 2) < (Huge(foe) ? 8.5 : Hopping ? 2.8 : 4.6))
            return true
    return false
}
Dodge(place) {
    global DangerShots
    dodged := false
    static shot := 0
    if (S["Mobs"] = "Ignore")
        return false
    loop 12 {
        HopTick()
        near := Threats()
        if !near.Length
            break
        if (S["Debug"] && DangerShots < 30 && !dodged && A_TickCount - shot > 2500)
            shot := A_TickCount, DangerShots++, Snapshot("danger-" Format("{:02}", DangerShots))
        Status(near[1].boss ? "Boss! Going around him" : near[1].ghost ? "Got hit! Moving away" : "Mob! Keeping away")
        Brake(place, 0.35)              ; thinking takes a moment, don't run off the edge meanwhile
        NameFoes()
        best := BestEscape(near, place)
        if (best = "") {
            Steer("")
            break
        }
        Move(best, 1.3), dodged := true
        LookAround()
        if (PromptBlue() > 20 && AtHive())
            break
    }
    return dodged
}
; Are we standing in a field? The game's messages alone can't tell: a red one can also mean the
; sprinklers are too close together.
OnGrass() {
    LookAround(), good := 0
    for way, share in Grass             ; grass on most sides. Rose has so many flowers at night that adding it all up came out too low
        good += share >= 0.13
    return good >= 5 || GrassTotal() > 3
}
LoadMobCode() {
    global MobCode
    text := ""
    text .= "QVdEichBVi2CAAAAQVVBVFVXVlNIgeyYAAAASImMJOAAAABEi6QkAAEAAImUJOgAAABEiYQk8AAAAESJjCT4AAAAQYH55gAAAA+OqQ4AAESJwk"
    text .= "iLvCTgAAAAiUQkcEG9HwAAAIPqLcdEJCBkAAAAQb7oAAAAQb9GAAAAiVQkEIuUJOgAAADHRCRcAAAAAAHSiVQkWEhj0kiNDJUAAAAAa5Qk6AAA"
    text .= "AGRIiUwkYEhj0kiNFJdIiVQkQGuUJOgAAABliVQkVIuUJOgAAAD32khj0kjB4gJIiVQkaA8fgAAAAACBvCTwAAAAQAEAAA+ODwkAALgTAQAASI"
    text .= "tUJEBBicGLRCQg6xMPH0AAQYPBA0Q5TCQQD47pCAAASWP5ixy6SI0MvQAAAABBidgPtvdED7bTRInrQcHoEEGJ80UPtsBEKcNBg+gfRA9Iw0SJ"
    text .= "8ynzQYHr6AAAAEQPSNtEiftEKdNBg+pGRA9I00U52EUPTMNBg/gaf5VBg/oaf4+LXAoEQYnYD7b3RA+200SJ60HB6BBBifNFD7bARCnDQYPoH0"
    text .= "QPSMNEifMp80GB6+gAAABED0jbRIn7RCnTQYPqRkQPSNNFOdhFD0zDQYP4Gg+POf///0GD+hoPjy////+LXAoIQYnYD7b3RA+200SJ60HB6BBB"
    text .= "ifNFD7bARCnDQYPoH0QPSMNEifMp80GB6+gAAABED0jbRIn7RCnTQYPqRkQPSNNFOdhFD0zDQYP4Gg+P2f7//0GD+hoPj8/+//9IY3QkXIX2fm"
    text .= "9Mi4QkCAEAAEjB5gRMAcYPH4AAAAAARYsQRY1a+kU5y39ERYtYBEGNWwZEOct8N0SJ3UGLWAhEKdVMY9XB/R9NadJWVVVVScHqIEEp6kaNVBMH"
    text .= "QTnCfA85ww+OjggAAA8fgAAAAABJg8AQTDnGdadFjVECQYP5AQ+OMQwAAEGNWf9Ig+8FQYnESGPbRIscmkSJ7UWJ2ESJ2EUPtttBwegQD7b0RQ"
    text .= "+2wEQpxUGD6B9ED0jFRIn1KfWB7ugAAAAPSPVEif1EKd1Bg+tGRA9I3UE58EQPTMZBg/gafwpBg/saD44ZBQAARIngRI1DAUGNeQNEiVQkKEWJ"
    text .= "wkmJ0Il8JCSLvCTwAAAAi1QkJMdEJAwFAAAARI1n/EiJTCQwiUQkTESJTCRQRDniD41wAQAASItEJDCLTCQoMdtEiVQkSIlcJAhFMcmJTCQYSo"
    text .= "1EAAxMiUQkOOtAZi4PH4QAAAAAAEGD+QUPj7YEAACJVCQYRTHJx0QkCAAAAACDwgFIg8AERDniD43dAAAAi3wkDEE5+Q+P0AAAAESLAESJ7kSJ"
    text .= "/USJwUSJw0UPtsDB6RAPtv+LXCQID7bJQYn6RIn3QYnLKc5Bg+sfRA9I3kSJ1kQp14Hu6AAAAA9I90SJx0QpxYPvRg9I/UE580QPTN5Bg/saQA"
    text .= "+exoPzAUGJ20Eh84P/GkAPnsZBIfO+agAAACnOg+lqD0jOvhMAAABEKdZBg+oTRA9I1r4bAAAARCnGQYPoG0QPSMZEOdFBD0zKg/kYfwpBg/gY"
    text .= "D45XBQAARYTbD4UO////g8IBQYPBAUiDwAREOeIPjCP///9Ei1QkSItEJBhMi0QkOEQp0I1QAYP6J383g3wkDEEPhJYGAACLVCQkx0QkDEEAAA"
    text .= "BEOeIPjJD+//+LRCQoiUQkGItEJBhEKdCNUAGD+id+yYnBiUQkdESLTCRQg+kniVQkSItEJExMicJFidCB+cwBAAAPh04GAACLfCRYi0wkVEGN"
    text .= "WgKJRCQISGPbTItkJGgp+UiLvCTgAAAASGPJSAHZTI0cj4nHDx9AAEWLC0SJ7Yn+jX//RInJRInIRQ+2ycHpEA+2xA+2yUGJwinNg+kfD0jNRI"
    text .= "n1KcVBgeroAAAARA9I1USJ/UQpzUGD6UZED0jNTQHjRDnRQQ9MyoP5Gn8KQYP5Gg+OcAkAAItEJAhMY0wkVIlEJAxBicNBicKLjCT4AAAASIu8"
    text .= "JOAAAABEiUQkHEEp80kB2Yl0JChEjWH+SGOMJOgAAABKjRyPRInmSMHhAkSJ30E58n13QYH7xwAAAA+PPQkAAESLC0GNQgFFieyJRCQIRYnIRI"
    text .= "nIRQ+2yUHB6BAPtuxFD7bARSnEQYPoH0UPSMRFifRBKeyB7egAAABBD0jsRYn8RSnMQYPpRkUPSMxBg8MBSAHLQTnoRA9MxUGD+Bp/CkGD+RoP"
    text .= "jskIAACNXwGLbCRIi0QkDERr2w6JXCQ4RItEJByLdCQoRItMJCRBOesPjGv6//9EjRxbQTnrD49e+v//i5wk6AAAAExjXCR0TWPISIlUJHhIiU"
    text .= "wkKItUJBi9HwAAAIn5D6/eTImMJIAAAABNAdlJ99NJweMCiUQkTEyJXCQwiZwkjAAAAEhj20kB2UiLnCTgAAAARIlUJFCJtCSIAAAATo1kiwRF"
    text .= "Mckx2zlUJBwPjxEBAABIi0QkMIlcJAgx9kSJTCQMTo0UIA8fgAAAAABBixJBietEifOJ0A+2/g+20sHoEEGJ+A+2wEGJwUEpw0GD6R9FD0jLQY"
    text .= "n7KftEif9BgevoAAAARA9I24nTKdeD60YPSN9FOdlFD0zLQYP5Gn8LQbkBAAAAg/safktBuWoAAABBKcGD6GpBD0jBQbkTAAAARSnBQYPoE0UP"
    text .= "SMFBuRsAAABBKdGD6htBD0jRRDnAQQ9MwIP4GA+ewEUxyYP6GEEPnsFBIcFJg8IERAHOTTnUD4VI////i1wkCESLTCQMSItEJCg580WNQQEPTN"
    text .= "5JAcRBg/gDD488BwAAQTnJD40zBwAAi1QkGEWJwTlUJBwPju/+//8x9uvHZg8fRAAAQYnYg/sBdA1Ig+sBSDnfD4V4+v//RIng6dH6//8PHwDH"
    text .= "RCQcAAAAAESLQAREie5Eif1EicFEicNFD7bAwekQD7b/D7bJQYn6RIn3QYnLKc5Bg+sfRA9I3kSJ1kQp14Hu6AAAAA9I90SJx0QpxYPvRg9I/U"
    text .= "E580QPTN5Bg/safwWD/xp+TEG7agAAAEEpy4PpakEPSMtBuxMAAABFKdNBg+oTRQ9I00G7GwAAAEUpw0GD6BtFD0jDRDnRQQ9MyoP5GA+Pi/v/"
    text .= "/0GD+BgPj4H7//9Ei0AIRInuRIn9RInBRInDRQ+2wMHpEA+2/w+2yUGJ+kSJ90GJyynOQYPrH0QPSN5EidZEKdeB7ugAAAAPSPdEicdEKcWD70"
    text .= "YPSP1BOfNED0zeQYP7Gn8Fg/8afkxBu2oAAABBKcuD6WpBD0jLQbsTAAAARSnTQYPqE0UPSNNBuxsAAABFKcNBg+gbRQ9Iw0Q50UEPTMqD+RgP"
    text .= "j+L6//9Bg/gYD4/Y+v//i0wkHEUxyb8BAAAAiVQkGIXJD0R8JAiJfCQI6d/5//9mDx9EAABBg/kFD45eAQAAx0QkHAEAAADpcf7//2YPH4QAAA"
    text .= "AAAINEJCACi1QkcItEJCBIi3wkYEgBfCRAi3wkWAF8JFQ50A+Mufb//0SLpCQAAQAASIuEJBgBAADHAOgDAABBjUQkCoXAD47NAAAAOYQk+AAA"
    text .= "AA+OwAAAAA+vhCToAAAAi5Qk8AAAAESNknr///9Ii5Qk4AAAAEiYTI0cgkljwkiNPIUAAAAAQYsEg4nCD7bMD7bAweoQQYnID7bSOcpED03CQT"
    text .= "nARA9MwEGB+M0AAAB+ZjnKQYnJRA9OykE5wUQPT8hFKchBg/h4fk1Bi1w7DEGJ0UGJ2A+29w+264nLQcHoEEUPtsBFKcFBKdBFD0jBKfMpzkGJ"
    text .= "8YnGRA9Iy4nrKe4pww9I3kU5yEUPTMFBg/gefwWD+x5+YYtEJFxIgcSYAAAAW15fXUFcQV1BXkFfw0GD+/kPhHj3//9FjUsK6cr1//9mDx9EAA"
    text .= "CJVCQYRTHJx0QkCAEAAADpXfj//w8fQACLRCRMRItMJFBMicJBg8EF6Zf1//8PHwCLtCTwAAAARY1EJBBEi7Qk6AAAAEWNTCQEx0QkDAAAAABF"
    text .= "jWwk/EeNZCQURQ+v8ESNhn7///+LtCToAAAAiUQkGMdEJAgAAAAAQQ+v8UiJfCQQQ40cBkKNLAZFichFhcB4LkiLhCTgAAAASGP9izy4QYn/Qc"
    text .= "HvEEGA/0p3E4n4gPxKdwxAD7b/g/9Lg1QkCABEiedEKcc5vCT4AAAAfi5Ii4Qk4AAAAEhj+4s8uEGJ/0HB7xBBgP9KdxOJ+ID8SncMQA+2/4P/"
    text .= "S4NUJAwAQYPoAQOcJOgAAAArrCToAAAARTnFD4V1////i2wkCEiLfCQQi0QkGIXtD46i/v//i1wkDIXbD46W/v//i5wk8AAAAMdEJAgAAAAAMe"
    text .= "1EjUO2Q40cBolcJBBCjRwGRYnIiVwkDEWFwHgsTIu8JOAAAABIY1wkDEGLHJ9Bid9Bwe8QQYD/SncOgP9KdwkPttuD+0uD1QBEieNEKcM5nCT4"
    text .= "AAAAfi5Mi7wk4AAAAEhjXCQQQYscn0GJ30HB7xBBgP9KdxCA/0p3Cw+224P7S4NUJAgAQYPoAUSLvCToAAAARAF8JBBEKXwkDEU5xQ+Fc////4"
    text .= "XtD47Z/f//RItEJAhFhcAPjsv9//+LnCTwAAAAMe1EjUPeRo08BkUBxjH2RYXJeCpIi5wk4AAAAE1jx0KLHINBidhBwegQQYD4SncOgP9KdwkP"
    text .= "ttuD+0uD1gBFieBFKchEOYQk+AAAAH4qSIucJOAAAABNY8ZCixyDQYnYQcHoEEGA+Ep3DoD/SncJD7bbg/tLg9UAQYPpAUQDtCToAAAARCu8JO"
    text .= "gAAABFOc0PhXr///+F9g+OJ/3//4XtD44f/f//SY1cOwiLvCTwAAAARYnQSYnejXffRYte/InVRYnZRInbRQ+220HB6RAPtv9FD7bJRCnNQSnR"
    text .= "RA9IzYnNKf0pzw9I/YnFRCndQSnDRA9I3UE5+UQPTM9Bg/ktfwpBg/stD46nAAAARYseideJzUWJ2USJ20UPtttBwekQRQ+2yUQpz0Ep0UQPSM"
    text .= "8Ptv8p/SnPD0j9icVEKd1BKcNED0jdQTn5RA9Mz0GD+S1/BkGD+y1+W0SJwEQp0IPABmnA6AMAAD1iogEAD49T/P//SGPQwfgfSGnSKY2PTEjB"
    text .= "+iUpwkiLhCQYAQAAiRDpMfz//2YuDx+EAAAAAABFicjpNvT//8dEJFwAAAAA6Sr7//9Bg8ABSYPGBEE58A+F9/7//+uSDx+EAAAAAACD/wEPhS"
    text .= "f2//+LRCQIvgEAAADpffb//2YPH4QAAAAAAESLVCQI6a72//+LRCQMRItMJCTptPH//2vbZItEJExEi0QkHGtMJEg+RItUJFBIi1QkeIu0JIgA"
    text .= "AAA5y3x+i0wkOEiLvCTgAAAAvegAAABBvEYAAADR+QHxD6+MJOgAAABEAcFIY8mLXI8ED7b/idlED7bLQYn7wekQvx8AAAAPtsmJ+ynLg+kfD0"
    text .= "jLietEKdtBgevoAAAARA9I20SJ40Qpy0GD6UZED0jLRDnZQQ9My4P5Gn8GQYP5Gn4KRItMJCTpBvH//0GNSv9Ii5wk4AAAAA+vjCToAAAARAHB"
    text .= "SGPJi0yLBEGJyQ+23UQPttmJ+UHB6RBFD7bJRCnJQYPpH0WJykQPSNGJ6SnZgevoAAAAQYnZRA9IyUSJ4UQp2UGD60ZED0jZRTnKRInJQQ9Nyo"
    text .= "P5Gn+IQYP7Gn+CRI1m/EWF5A+O2QEAAIuMJOgAAABIi7wkgAAAAIlEJAxEjQyNAAAAAIuMJIwAAABEKclIY8lIjUwPBEiLvCTgAAAASI08j41O"
    text .= "y4lMJAjrbA8fgAAAAABBulQAAABBKcKD6FRBD0jCQbo9AAAARSnKQYPpPUUPSMpBuioAAABBKcqD6SpBD0jKRDnIQQ9MwYP4Cn8Jg/kKD46FAA"
    text .= "AAi0QkCEE5xA+EOQEAAEiLRCRoSAHHQYPsAQ+EJwEAAIsPQbugAAAAvUoAAACJyA+23Q+2ycHoEEGJ2bt0AAAAD7bAQYnCQSnDQYHqoAAAAEUP"
    text .= "SNNFictEKctBg+t0RA9I24nLKc2D60oPSN1FOdpFD0zTQYP6EA+PPv///4P7EA+PNf///4tEJAy/AQAAAESLZCRcRYXkfldIY0wkSEyLnCQIAQ"
    text .= "AARTHSSInLSGnJVlVVVcH7H0jB6SAp2Y1ZCUWLSwiJ8USJzSn1RCnJD0jNOct8D0U5QwR8CYtMJBhBOQt+b0GDwgFJg8MQRTnUdc+LXCRcO5wk"
    text .= "EAEAAH08TIuMJAgBAACNDJ0AAAAARItUJBiDwwFIY8mJXCRcRYkEiUiDwQFMjQSNAAAAAEWJFIlDiXQBBEOJfAEIRItMJBhBg8EJ6bDu//+LRC"
    text .= "QMMf/pPf///0KNDJUAAAAATIucJAgBAABIi5wkCAEAAEhjyUyNDI0EAAAATI0Ui00By0GLC0ErCjlMJHR+HItMJBhFiQJBiQtIi4wkCAEAAEKJ"
    text .= "dAkEQol8CQhEi0wkGEGDwQTpRe7//w=="
    MobCode := LoadCode(text)
}
/*
(* Finds mob HP bars. out: x1,x2,top,boss. hp: your own health in 1/1000 (1000 when the bar isn't shown). *)
static inline int near(unsigned c,int r,int g,int b,int t){int R=(int)(c>>16&255)-r,G=(int)(c>>8&255)-g,B=(int)(c&255)-b;
  if(R<0)R=-R;if(G<0)G=-G;if(B<0)B=-B;return R<=t&&G<=t&&B<=t;}
#define GRN(c) near(c,0x1f,0xe8,0x46,26)
#define RED(c) near(c,0x6a,0x13,0x1b,24)
(* your health bar has a thin black line around it, above and below *)
static inline int dark(unsigned c){return (c>>16&255)<75&&(c>>8&255)<75&&(c&255)<75;}
static inline int frame(const unsigned*px,int pitch,int H,int x,int y){
  int up=0,dn=0;for(int i=6;i<=13;i++){if(y-i>=0&&dark(px[(y-i)*pitch+x]))up++;if(y+i<H&&dark(px[(y+i)*pitch+x]))dn++;}
  return up>=1&&dn>=1;}
__attribute__((ms_abi,section(".text.a"))) int mobs(const unsigned *px,int pitch,int W,int H,int off,int *out,int maxout,int *hp){
  int n=0;
  for(int y=100;y<H-130;y+=2){const unsigned *p=px+y*pitch;
    for(int x=275;x<W-45;x+=3){
      if(!GRN(p[x])||!GRN(p[x+1])||!GRN(p[x+2]))continue;
      int skip=0;for(int i=0;i<n;i++){int w=out[i*4+1]-out[i*4];if(x>=out[i*4]-6&&x<=out[i*4+1]+6&&y<out[i*4+2]+w/3+8&&y>=out[i*4+2]){skip=out[i*4+1]+7;break;}}
      if(skip){x=skip;continue;}
      int a=x,b=x+2;
      while(a>1&&x-a<4&&GRN(p[a-1]))a--;
      int w=0;
      for(int lim=5;lim<=65;lim+=60){               (* the HP text can cut the bar in two *)
        int red=0,gap=0,b2=x+2;
        for(int i=b2+1;i<W-4&&gap<=lim;i++){unsigned c=p[i];int g=GRN(c)&&!red,r=RED(c);
          if(g||r){if(gap>5&&!((GRN(p[i+1])||RED(p[i+1]))&&(GRN(p[i+2])||RED(p[i+2])))){gap++;continue;}b2=i;gap=0;if(r)red=1;}else gap++;}
        b=b2;w=b-a+1;if(w>=40)break;}
      if(w<40||w>500){x+=2;continue;}
      int top=y,q=a+2;while(top>1&&GRN(px[(top-1)*pitch+q]))top--;
      int bot=y;while(bot<H-2&&bot-top<200&&GRN(px[(bot+1)*pitch+q]))bot++;
      int h=bot-top+1;
      if(h*14<w||h*3>w)continue;
      (* a real bar is filled from end to end. Bloom flowers have a rounded, mostly dark one *)
      int most=0;for(int k=0;k<4&&k<h;k++){const unsigned*z=px+(top+k)*pitch;int c=0;for(int i=a;i<=b;i++)c+=GRN(z[i])||RED(z[i]);if(c>most)most=c;}
      if(most*100<w*62)continue;
      if(!GRN(px[(top+h/2)*pitch+a+1])||!GRN(px[(bot-1)*pitch+a+1]))continue;
      int boss=0;
      for(int i=4;i<54&&top-i>0;i++){unsigned c=px[(top-i)*pitch+a+4];if(near(c,0xa0,0x74,0x4a,16)||near(c,0x54,0x3d,0x2a,10)){boss=1;break;}}
      int hit=-1;for(int i=0;i<n;i++){int d=top-out[i*4+2];if(d<0)d=-d;if(d<w/3+10&&a<=out[i*4+1]&&b>=out[i*4]){hit=i;break;}}
      if(hit>=0){if(w>out[hit*4+1]-out[hit*4]+1){out[hit*4]=a;out[hit*4+1]=b;out[hit*4+2]=top;out[hit*4+3]=boss;}x=b+1;continue;}
      if(n<maxout){out[n*4]=a;out[n*4+1]=b;out[n*4+2]=top;out[n*4+3]=boss;n++;}
      x=b+6;
    }}
  (* the health bar at the top right *)
  *hp=1000;int y=off+10,x0=W-134,x1=W-33;
  if(y>0&&y<H){const unsigned *p=px+y*pitch;unsigned c=p[x0];int R=c>>16&255,G=c>>8&255,B=c&255,hi=R>G?R:G,lo=R<G?R:G;if(B>hi)hi=B;if(B<lo)lo=B;
    if(hi>205&&hi-lo>120&&near(p[x0+3],R,G,B,30)&&frame(px,pitch,H,x0+4,y)&&frame(px,pitch,H,x0+60,y)&&frame(px,pitch,H,W-34,y)){int e=x0;while(e<x1&&(near(p[e+1],R,G,B,45)||near(p[e+2],R,G,B,45)))e++;
      *hp=(e-x0+6)*1000/(x1-x0+6);if(*hp>1000)*hp=1000;}}
  return n;}
*/
