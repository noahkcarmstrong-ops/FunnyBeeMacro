; Knows which zone you're standing in by looking at it: the colors of the flowers, the size of the field, what's
; around it and the game's own "+Honey (from Rose Field)". The field you picked in the menu is never used for this.
; Shares of white, red and blue flowers are from the wiki tables at bloxodes.com.
global FLOWERS := Map("Sunflower", [70, 15, 15], "Dandelion", [85, 5, 10], "Mushroom", [30, 70, 0], "Blue Flower", [30, 0, 70]
    , "Clover", [33, 33, 33], "Strawberry", [25, 75, 0], "Spider", [100, 0, 0], "Bamboo", [25, 0, 75], "Pineapple", [90, 5, 5]
    , "Stump", [18, 7, 75], "Cactus", [5, 47, 48], "Pumpkin", [60, 20, 20], "Pine Tree", [15, 0, 85], "Rose", [15, 85, 0]
    , "Mountain Top", [0, 50, 50], "Coconut", [85, 8, 7], "Pepper", [15, 85, 0])
; F2 farms this one, whatever the menu says. "" when you started with F1.
global ZoneField := "", ZoneSure := true

; How much red and blue there is in the flowers around you: [colored share of the picture, blue share of the colored part, green share]
FlowerMix() {
    UpdateWindow()
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), red := blue := green := all := n := 0
    Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data)
    y := windowHeight * 35 // 100
    while (y < windowHeight * 88 // 100) {
        line := scan0 + y * stride, x := windowWidth * 20 // 100, y += 6
        while (x < windowWidth * 80 // 100) {
            c := NumGet(line + x * 4, "uint"), r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255, x += 6, n++
            ; compared with each other, so night doesn't matter
            if (g > r * 1.25 && g > b * 1.25)
                green += g > 35
            else if (r > g * 2 && r > b * 2 && r > 70)
                all++, red += Grassy(line, x - 6)
            else if (b > r * 1.7 && b > g * 1.35 && b > 70)
                all++, blue += Grassy(line, x - 6)
        }
    }
    Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp)
    return [all / n, blue / Max(1, red + blue), green / n, (red + blue) / n]
}
; Real flowers, not just something green: red, blue or white spots with grass on both sides
FlowersInSight() {
    UpdateWindow()
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), seen := n := 0
    Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data)
    y := windowHeight * 20 // 100
    while (y < windowHeight * 85 // 100) {
        line := scan0 + y * stride, x := windowWidth * 15 // 100, y += 5
        while (x < windowWidth * 85 // 100) {
            c := NumGet(line + x * 4, "uint"), r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255, x += 5, n++
            if (r > g * 2 && r > b * 2 && r > 70 || b > r * 1.7 && b > g * 1.35 && b > 70 || Min(r, g, b) > 110 && Max(r, g, b) - Min(r, g, b) < 45)
                seen += Grassy(line, x - 5)
        }
    }
    Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp)
    return seen / n >= 0.006
}
; A flower has grass left and right of it. Walls, fire and bombs don't, and they made Blue Flower look like Cactus.
Grassy(line, x) {
    left := right := false
    loop Max(2, windowHeight // 200) {
        c := NumGet(line + (x - A_Index * 6) * 4, "uint"), g := c >> 8 & 255, left := left || g > (c >> 16 & 255) * 1.25 && g > (c & 255) * 1.25
        c := NumGet(line + (x + A_Index * 6) * 4, "uint"), g := c >> 8 & 255, right := right || g > (c >> 16 & 255) * 1.25 && g > (c & 255) * 1.25
        if (left && right)
            return 1
    }
    return 0
}
; Points for how well a zone fits what we see. 0 is a perfect fit, every point less is a real difference.
ZoneFits(mix, spans, looks, mine := true) {
    list := [], most := mine ? MyBees() : MaxBees()
    for name, f in FLOWERS {
        if (most && PLACES[name].bees > most)       ; you can't be in a zone you can't get into
            continue
        points := 0, colored := f[2] + f[3]
        if (mix[3] > 0.05) {
            seen := mix[1] / mix[3]      ; colored flowers against grass: about 0.7 where all of them are
            if (mix[4] > 0.008 && colored)
                points -= Min(7, ((mix[2] - f[3] / colored) / 0.16) ** 2)
            points -= Min(4, (Max(0, Abs(seen - colored * 0.0065) - 0.12) / 0.15) ** 2)
        }
        place := PLACES[name], best := 16
        for turned in [false, true] {   ; we don't know which way we look at it yet
            w := 2 * (turned ? place.long : place.wide), l := 2 * (turned ? place.wide : place.long), off := 0
            if spans[1]
                off += Min(8, ((spans[1] - w) / 1.3) ** 2)
            if spans[2]
                off += Min(8, ((spans[2] - l) / 1.3) ** 2)
            best := Min(best, off)
        }
        points -= best
        if looks.Has(name)
            points += 8 * Max(0, looks[name] - 0.3)
        list.Push({name: name, points: points})
    }
    loop list.Length {                  ; best first
        i := A_Index
        loop i - 1
            if (list[i - A_Index + 1].points > list[i - A_Index].points)
                t := list[i - A_Index + 1], list[i - A_Index + 1] := list[i - A_Index], list[i - A_Index] := t
    }
    return list
}
; For testing: in every zone, would it have known where it is without the game saying it? It's in the right zone anyway, so nothing can go wrong
global BlindTest := false
TestEyes() {
    global Here, BlindTest := true, TripPath := []
    before := Here, field := Stat.field, view := RouteCam, Here := 0
    try name := KnowZone(&sure, false)
    finally
        Here := before, Stat.field := field, BlindTest := false
    Log("Zone check " (name = field ? sure ? "good" : "good, but not sure" : sure ? "BAD" : "wrong, but it knew it wasn't sure") ": this is " field " and it says " name)
    if (name != field)
        Mistake("thought this was " name)
    LookToward(view)
}
; Where the way home came past, as spots on the map. Empty when it doesn't know how it got here.
global TripPath := []
; A zone far away from everything we came past can't be this one, however much it looks like it: no walking from Stump to Pumpkin.
Reachable(list) {
    if (TripPath.Length < 2)
        return list
    for z in list
        if WORLD.Has(z.name)
            z.points -= Min(12, Max(0, FarFromPath(z.name) - 25) / 4)
    return BestFirst(list)
}
FarFromPath(name) {
    c := WORLD[name], place := PLACES[name], odd := Mod(FieldCam(name), 4) = 2, w := odd ? place.long : place.wide, l := odd ? place.wide : place.long, near := 999
    loop TripPath.Length - 1 {
        a := TripPath[A_Index], b := TripPath[A_Index + 1]
        loop 11
            t := (A_Index - 1) / 10, near := Min(near, Max(Abs(a[1] + (b[1] - a[1]) * t - c[1]) - w, Abs(a[2] + (b[2] - a[2]) * t - c[2]) - l))
    }
    return near
}
BestFirst(list) {
    loop list.Length {
        i := A_Index
        loop i - 1
            if (list[i - A_Index + 1].points > list[i - A_Index].points)
                t := list[i - A_Index + 1], list[i - A_Index + 1] := list[i - A_Index], list[i - A_Index] := t
    }
    return list
}
; A picture to hold against the map. The flowers have to be in focus for it, then it knows how high the camera hangs
MapPicture() {
    global Here, FieldLocked
    before := Here, field := Stat.field, locked := FieldLocked, job := 0
    try {
        Here := 0, FieldLocked := true  ; that's when it locks onto the flowers, and without a zone it leaves our spot alone
        loop 5 {
            LookAround()
            if (A_TickCount - GridAt < 300)
                break
            Wait(60)
        }
        if (A_TickCount - GridAt > 300)
            return 0
        Here := PLACES["Pineapple"], Stat.field := "Pineapple"      ; any zone will do, this is only for the spots on the screen it looks at
        if EnvReady() {
            UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
            Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data), job := EnvLook(scan0, stride, 0, 0)
            Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp)
        }
    } finally
        Here := before, Stat.field := field, FieldLocked := locked, EnvForget()
    return job && job.differ >= 50 ? job : 0
}
; Draws what you'd see in each of the likely zones, from every spot and in all four directions, and keeps the one that looks like the screen.
; On real pictures the right zone came out on top, also the two times the flowers and the size got it wrong
MapPicks(list, jobs, &told) {
    global Here
    told := false
    if !jobs.Length
        return (Log("No clear picture to hold against the map"), list)
    before := Here, field := Stat.field, best := 999, t0 := A_TickCount, text := ""
    try for i, z in list {
        if (i > 8 || z.points < list[1].points - 14 || !ENV_MID.Has(z.name))
            break
        Here := PLACES[z.name], Stat.field := z.name
        if !EnvReady()
            continue
        sum := 0
        for job in jobs
            job.dir := 0, job.row := 0, job.best := [0, 0, 0, 0], job.rows := [], EnvWork(job), sum += job.win.cost
        z.cost := sum / jobs.Length, best := Min(best, z.cost), text .= ", " z.name " " Round(z.cost, 1)
    } finally
        Here := before, Stat.field := field, EnvForget()
    Log("Against the map (less is better): " SubStr(text, 3) " in " (A_TickCount - t0) " ms")
    if (best > 50)                      ; nothing fits: too dark, or something's in front of the camera
        return list
    told := true
    for z in list
        z.points -= z.HasProp("cost") ? Min(12, (z.cost - best) * 1.2) : 12
    return BestFirst(list)
}
; Looks around and works out the zone. sure := false when two of them look alike and the game hasn't said the name yet.
KnowZone(&sure, mine := true) {
    sure := true
    if (!BlindTest && (name := FieldFromMessages()) != "")
        return (Log("The game says this is " name), name)
    ; the size: wherever both edges are in sight
    view := FitsHere(), spans := [view[1] >= 0 && view[2] >= 0 ? view[1] + view[2] : 0, view[3] >= 0 && view[4] >= 0 ? view[3] + view[4] : 0]
    mixes := [], looks := Map(), jobs := []
    loop 4 {
        Wait(200), mixes.Push(FlowerMix()), look := ViewNow()
        if (A_Index < 3 && (job := MapPicture()))
            jobs.Push(job)
        for f in FIELDS
            if ((v := KnownView(f)) != "")
                looks[f] := Max(looks.Get(f, 0), Alike(look, v))
        if (!BlindTest && (name := FieldFromMessages()) != "") {
            Turn(A_Index = 1 ? 0 : A_Index = 2 ? -2 : A_Index = 3 ? 4 : 2)
            return (Log("The game says this is " name), name)
        }
        Turn(2)
    }
    mix := [0, 0, 0, 0]
    for m in mixes
        loop 4
            mix[A_Index] += m[A_Index] / 4
    list := Reachable(ZoneFits(mix, spans, looks, mine))
    Log(Format("Zone by looks: colored {:.2f}, of that blue {:.2f}, green {:.2f}, size {:.0f} x {:.0f} -> {} {:.1f}, {} {:.1f}, {} {:.1f}"
        , mix[1], mix[2], mix[3], spans[1], spans[2], list[1].name, list[1].points, list[2].name, list[2].points, list[3].name, list[3].points))
    byFlowers := list[1].name, list := MapPicks(list, jobs, &told), lead := list[1].points - list[2].points
    ; The size only when the map can't tell: walking for it takes long, and a rock in the way once turned Pineapple into Pumpkin
    if (lead < 3 && !told && !BlindTest) {
        Status("Measuring this zone")
        if ((name := MeasureZone(spans)) != "")
            return (Log("The game says this is " name), name)
        first := list[1].name, list := Reachable(ZoneFits(mix, spans, looks, mine)), lead := list[1].name = first ? list[1].points - list[2].points : 0      ; two different answers is no answer
        Log(Format("Measured {:.1f} x {:.1f} -> {} {:.1f}, {} {:.1f}", spans[1], spans[2], list[1].name, list[1].points, list[2].name, list[2].points))
    }
    sure := lead >= 3
    ; Sure and wrong is the worst there is. So the flowers and the map have to say the same, or the map alone very clearly. On all 78 checks of one day
    ; that let no wrong one through. Not sure only means a reset or joining again
    if (told && sure) {
        first := second := 999, byMap := ""
        for z in list
            if z.HasProp("cost") {
                if (z.cost < first)
                    second := first, first := z.cost, byMap := z.name
                else
                    second := Min(second, z.cost)
            }
        sure := byMap = byFlowers && first < 43 || second - first >= 7 && first < 35 && byMap = list[1].name
    }
    return list[1].name
}
; Before leaving a zone we only guessed: the way home is written for one zone, so wait for the game to say its name.
; Every token and every bit of instant honey shows it.
MakeSure() {
    if (ZoneField = "" || ZoneSure)
        return
    Status("Making sure which zone this is"), HoldMouse()
    loop 40 {
        if ((name := FieldFromMessages()) != "") {
            if (name != Stat.field)
                Log("The game says this is " name ", not " Stat.field), MoveInto(name)
            global ZoneSure := true
            return
        }
        Wait(500)
        if (Mod(A_Index, 6) = 0)        ; new flowers give new messages
            Move(["w", "d", "s", "a"][Mod(A_Index // 6, 4) + 1], 2), Steer("")
    }
    Log("The game never said which zone this is")
}
; It turned out to be another zone than we thought: stay here and go on in the right one.
class OtherZone extends Error {
}
MoveInto(name) {
    ZoneSure0 := ZoneSure               ; F2 was sure? Then that stays the zone to farm, wherever it ended up
    global Tracks := [], Target := 0, Foes := [], Cam := 0, RouteCam := 0, FieldLocked := false, ZoneSure := true, Fakes := []
    ReleaseAll()
    if (ZoneField != "" && !ZoneSure0)
        global ZoneField := name
    Tell("This is " name "! Farming here.")
    if !AlignCamera()
        Log("Couldn't straighten the camera here")
    SettleZone(name)
}
; Walks to where one edge shows and then the other way until the opposite one shows. Fills in both sizes.
; Returns the name instead when the game says it on the way.
MeasureZone(spans) {
    for axis, way in [["d", "a"], ["w", "s"]] {
        if spans[axis]
            continue
        ends := []
        for i, key in way {
            nr := (axis - 1) * 2 + i, far := -1
            loop 16 {
                LookAround(), e := LastSee[nr]
                if (e.lines >= (nr = 4 ? 3 : 5) && e.off <= 1) {
                    LookAround(), e2 := LastSee[nr]      ; two looks have to agree
                    if (e2.lines >= 3 && Abs(e2.far - e.far) < 1.2)
                        far := (e.far + e2.far) / 2
                } else if EdgeAhead(key)
                    far := 2.6
                if (far >= 0)
                    break
                if Threats().Length
                    return (Steer(""), "")
                Move(key, 2)
                if (Mod(A_Index, 3) = 0 && (name := FieldFromMessages()) != "")
                    return (Steer(""), name)
            }
            Track(0)
            if (far < 0)
                break
            ends.Push((axis = 1 ? OdoX : OdoY) + (i = 1 ? far : -far))
        }
        Steer("")
        if (ends.Length = 2 && ends[1] - ends[2] > 14 && ends[1] - ends[2] < 46)
            spans[axis] := ends[1] - ends[2]
    }
    return ""
}
