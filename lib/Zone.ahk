; Starting right where you stand. The macro doesn't know how you got here, so it works everything out by
; looking: the flowers grow in straight rows, so their angle gives the camera angle. The game's messages
; give the zone. The edges give your spot. And what's around the field gives the way home.
global FacedWas := false, SideVote := 0, YawCode := 0, DegPx := 0, NoWayHome := false, LastSee := [], CamTime := 0

; Angle of the camera against the flower rows, -45 to 45 degrees. sure: how much better than any other angle.
ReadYaw() {
    static tab := Buffer(16384), k := Buffer(160), buf := Buffer(480000), res := Buffer(12), ready := false
    if !ready {
        loop 1024
            NumPut("double", Cos((A_Index - 1) * 6.283185307 / 1024), tab, (A_Index - 1) * 8), NumPut("double", Sin((A_Index - 1) * 6.283185307 / 1024), tab, 8192 + (A_Index - 1) * 8)
        LoadYawCode(), ready := true
    }
    UpdateWindow(), SetGeometry()
    for i, v in [windowWidth / 2, windowHeight / 2, Lens.f, Lens.up, Lens.c, Lens.s, Lens.back, 0.11, -8, -5, 1, 0, 1 / 0.95, 0, 1 / 1.05, 1, 1000, 1024, 100, 10000]
        NumPut("double", v, k, (i - 1) * 8)
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data)
    DllCall(YawCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight, "ptr", tab, "ptr", k, "ptr", buf, "ptr", res, "int")
    Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp)
    sure := NumGet(res, 4, "int") / 100, strong := NumGet(res, 8, "int")
    return {angle: NumGet(res, 0, "int") / 4, sure: strong >= 10 ? sure : 0}
}
; Drags the camera like you do, with the right mouse button. Plus is right.
DragCamera(px) {
    Guard()
    hold := WantHold, LetGo()
    x := windowWidth // 2, y := windowHeight // 2, left := Abs(Round(px)), dir := px > 0 ? 1 : -1
    PointAt(x, y)
    Sleep 30
    Click "Right Down"
    Sleep 40
    while (left > 0) {
        go := Min(left, 25), left -= go
        MouseMove go * dir, 0, 0, "R"
        Sleep 12
    }
    Sleep 40
    Click "Right Up"
    Sleep 90
    PointAt(350, offsetY + 100)
    if hold
        HoldMouse()
}
; Turns the camera until it looks straight along the flower rows.
AlignCamera() {
    global DegPx
    blind := 0, still := 0, wild := 0
    loop 24 {
        y1 := ReadYaw()
        if (y1.sure < 2.8) {            ; bees or bombs in the way, look again
            if (++blind > 8)
                return false
            Wait(250)
            continue
        }
        if (Abs(y1.angle) <= 0.8)
            return true
        ; the first time, a small turn shows how fast your mouse turns the camera. Big turns go in steps
        px := DegPx ? Max(-18, Min(18, y1.angle)) / DegPx : 14
        if (Abs(px) < 1)
            return true
        DragCamera(px), Wait(120)
        y2 := ReadYaw()
        if (y2.sure < 2.8)
            continue
        turned := y1.angle - y2.angle
        turned -= turned > 45 ? 90 : turned < -45 ? -90 : 0
        if (Abs(turned) < 0.3) {
            if (++still >= 3)
                return Abs(y2.angle) < 2.5
            continue
        }
        rate := turned / px
        if (!DegPx && rate > 0.02 && rate < 2.8)
            DegPx := rate
        else if (DegPx && Abs(px) >= 10 && rate > DegPx * 0.6 && rate < DegPx * 1.6)
            DegPx := DegPx * 0.5 + rate * 0.5
        else if (DegPx && Abs(px) >= 10 && ++wild >= 3)
            DegPx := 0, wild := 0       ; doesn't add up, so measure again
    }
    return Abs(ReadYaw().angle) < 2.5
}
; Which way the camera faces in this field after coming from the hive. 0 = the hives.
FieldCam(field) {
    sum := 0
    for step in HomeWay(field)
        if RegExMatch(step, "^turn (-?\d+)$", &m)
            sum += Integer(m[1])
    return Mod(16 - sum, 8)
}
; ---- what a field looks like from its middle: 30 x 8 colors of what's above and around it
ViewNow() {
    static tw := 30, th := 8
    k := windowHeight / 1009, out := "", x0 := windowWidth / 2 - 680 * k, y0 := 66 * k, cw := 48 * k, ch := 33 * k
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data)
    loop th {
        row := A_Index - 1
        loop tw {
            col := A_Index - 1, r := g := b := 0
            loop 6 {                    ; the average of 48 spots in each box
                line := scan0 + Round(y0 + (row + (A_Index - 0.5) / 6) * ch) * stride
                loop 8
                    c1 := NumGet(line, Round(x0 + (col + (A_Index - 0.5) / 8) * cw) * 4, "uint"), r += c1 >> 16 & 255, g += c1 >> 8 & 255, b += c1 & 255
            }
            out .= Format("{:02x}{:02x}{:02x}", r // 48, g // 48, b // 48)
        }
    }
    Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp)
    return out
}
Alike(one, two) {                       ; 1 = the same view, around 0 = nothing in common
    a := Numbers(one), b := Numbers(two), sum := 0
    loop a.Length
        sum += a[A_Index] * b[A_Index]
    return sum / a.Length
}
Numbers(hex) {                          ; only the pattern counts, not how bright the day is
    out := []
    loop StrLen(hex) // 2
        out.Push(Integer("0x" SubStr(hex, A_Index * 2 - 1, 2)))
    n := out.Length // 3
    loop 3 {
        c := A_Index, mean := 0, dev := 0
        loop n
            mean += out[(A_Index - 1) * 3 + c] / n
        loop n
            dev += (out[(A_Index - 1) * 3 + c] - mean) ** 2 / n
        dev := Sqrt(dev) + 0.001
        loop n
            i := (A_Index - 1) * 3 + c, out[i] := (out[i] - mean) / dev
    }
    return out
}
KnownView(field) {
    mine := IniRead(A_ScriptDir "\views.ini", "Views", field, "")
    return mine != "" ? mine : IniRead(A_ScriptDir "\lib\views.ini", "Views", field, "")
}
SaveView(field) => IniWrite(ViewNow(), A_ScriptDir "\views.ini", "Views", field)
; Looks in all four directions and turns to the one it knows. False if it isn't sure.
global ViewHint := 0
FaceKnownWay(field, halfOnly, least := 0.33) {
    if ((want := KnownView(field)) = "")
        return false
    loop 3 {
        scores := []
        loop 4 {
            Wait(220)
            scores.Push(Alike(ViewNow(), want))
            Turn(2)
        }
        Wait(150)
        if (Straight() || A_Index = 3)
            break
        Log("A turn got lost, looking around again"), AlignCamera()
    }
    best := 1, next := -9
    loop 4
        if (scores[A_Index] > scores[best])
            best := A_Index
    loop 4
        if (A_Index != best)
            next := Max(next, scores[A_Index])
    Log(Format("Looking around {}: {:.2f} {:.2f} {:.2f} {:.2f}", field, scores*))
    global ViewHint := scores[best] >= 0.25 && scores[best] - next >= 0.13 ? best : 0
    if (scores[best] < least || scores[best] - next < (scores[best] < 0.45 ? 0.2 : 0.12) || (halfOnly && Mod(best, 2) = 0))
        return false
    global FacedWas := best = 1         ; it was right all along
    Turn(best = 4 ? -2 : (best - 1) * 2)
    Wait(250)
    return Straight() && Alike(ViewNow(), want) > 0.3       ; really facing it now?
}
Straight() {
    y1 := ReadYaw()
    return y1.sure < 2.8 || Abs(y1.angle) < 8
}
; Works out the zone, the camera and your spot. Returns the zone's name, or throws with what's wrong.
; mine: you pressed F2 here, so this is the zone to farm. Otherwise it only wants to know where it is, and that never changes where it farms
FindZone(&guessed, mine := false) {
    global Here := 0, Cam := 0, RouteCam := 0, Tracks := [], Target := 0, PosX, PosY, FixCount, SpeedFix, ViewKnown, NoWayHome, Foes := [], CamTime
    Status("Looking at this zone")
    Steer("")
    ; Looking up from the floor instead of down on the field? Then the tilt keys are the other way around on this PC.
    found := false
    loop 4 {
        Zoom("zoomout"), SetTilt(50), Wait(250)
        if (found := SeesField()) {
            if (A_Index > 1)
                Log("The camera looked the wrong way, fixed. Page keys: down=" IniRead(INI, "Camera", "down", "lookdown"))
            break
        }
        if S["Debug"]
            Snapshot("f2-look-" A_Index)
        FlipTilt()                      ; 4 flips end where they started
    }
    if !found {
        if S["Debug"] {
            Log("F2: camera down=" IniRead(INI, "Camera", "down", "lookdown") ", grass=" Round(GrassTotal(), 2))
            Snapshot("f2-no-field")
        }
        throw StopRun("You're not in a zone. Stand in the middle of the flowers and press F2 again.")
    }
    if !AlignCamera()
        throw StopRun("I can't read the flowers here. Move to a spot with more flowers and press F2 again.")
    Status("Finding out which zone this is")
    HoldMouse()
    name := KnowZone(&sure, mine), guessed := !sure
    if mine
        global ZoneField := name, ZoneSure := sure
    if guessed
        Log("Most likely " name ", waiting for the game to say it")
    return SettleZone(name)
}
SettleZone(name) {
    global Here, Cam, RouteCam, PosX, PosY, FixCount, SpeedFix, ViewKnown, NoWayHome, CamTime
    place := PLACES[name], square := Abs(place.long - place.wide) < 2
    if !square && Sideways(place)
        Turn(2), Wait(200)
    Stat.field := name, PosX := PosY := 0, FixCount := -1, SpeedFix := SpeedFixes[OnBear], Here := place
    Settle()
    known := FaceKnownWay(name, !square)
    if known {
        FixCount := -1, PosX := PosY := 0, Settle()
    }
    Cam := RouteCam := FieldCam(name)
    if EnvPlace("Looking around")
        known := true
    ViewKnown := true, NoWayHome := !known, CamTime := A_TickCount
    Log("This is " name (known ? ", and I know the way home" : ", but I don't know the way home from here yet"))
    return name
}
Settle() {                              ; find your exact spot and go to the middle
    global FieldLocked
    locked := FieldLocked, FieldLocked := false
    try SettlePosition()
    finally FieldLocked := locked
}
SettlePosition() {
    global RouteCam := Cam              ; forward is where the camera looks now
    loop 4
        LookAround(), Wait(40)
    loop 12 {                           ; in a long field, walk on until you can see one of its ends
        if (LastSee[3].lines >= 5 || LastSee[4].lines >= 3 || EdgeAhead("w"))
            break
        Move("w", 2.5), LookAround()
    }
    Steer("")
    loop 4
        LookAround(), Wait(40)
    Dodge(Here)
    loop 3
        if GoToSpot(0, 0, Here)
            break
    Steer("")
}
; A missing edge isn't evidence for a quarter turn. Compare complete spans against
; BOTH dimensions. If the back edge is off screen, look forward from the other side.
Sideways(place) {
    global Here
    before := Here, Here := 0       ; don't relocate or chase tokens while the axes are changing
    try {
        views := [], score := 0
        loop 4 {
            if A_Index > 1
                Turn(2), Wait(250)
            view := FitsHere(), views.Push(view)
            sign := Mod(A_Index, 2) ? 1 : -1
            score += sign * (SpanVote(place, view[1], view[2]) - SpanVote(place, view[3], view[4]))
            if (A_Index = 2 && score) {
                Turn(-2), Wait(200)
                break
            }
            if (A_Index > 2)
                score -= sign * SpanVote(place, view[3], views[A_Index-2][3])
            if (A_Index = 4)
                Turn(2), Wait(200)
        }
        global SideVote := score
        Log("Field axes: " (score > 0 ? "keep" : score < 0 ? "quarter turn" : "uncertain, keeping angle") " (vote " score ")")
        return score < 0
    } finally {
        Here := before
    }
}
; Return a distance only if two scans agree and the edge itself is straight.
FitsHere() {
    samples := [[], [], [], []]
    loop 3 {
        LookAround()
        for i, edge in LastSee
            if (edge.lines >= (i = 4 ? 3 : 5) && edge.off <= 1.5)
                samples[i].Push(edge.far)
        Wait(40)
    }
    result := []
    for values in samples {
        dist := -1
        if (values.Length >= 2) {
            if (values.Length = 3 && Abs(values[1]-values[2]) > 1)
                values[Abs(values[1]-values[3]) < Abs(values[2]-values[3]) ? 2 : 1] := values[3]
            if (Abs(values[1]-values[2]) <= 1)
                dist := (values[1]+values[2])/2
        }
        result.Push(dist)
    }
    return result
}
SpanVote(place, a, b) {
    if (a < 0 || b < 0)
        return 0
    dx := Abs(a+b-2*place.wide), dy := Abs(a+b-2*place.long)
    if (Min(dx,dy) > 3 || Abs(dx-dy) < 2)
        return 0
    return dx < dy ? 1 : -1
}
; The first trip after F2: no hive, no cannon, just this field.
HereTrip() {
    name := FindZone(&guessed, true)
    if (S["SprinklerKey"] != "" && S["SprinklerKey"] != "0" && S["Sprinkler"] != "None")
        PlaceSprinklers(Here)
    UpdateBoosts()
    if (!ReadyToSell() && !Farm(guessed))
        return false
    MakeSure()
    Status("Going home")
    GoHome()
    return Convert()
}
; The way back isn't known, even if the trip ended early.
WaitAtHive() {
    global NoWayHome := false, ViewKnown := false, AtHome, PausedMs
    ReleaseAll()
    Tell("I don't know the way home from " Stat.field " yet. Walk to your hive and I'll go on from there.")
    Status("Walk to your hive, then I go on")
    t0 := A_TickCount
    loop {
        Sleep 400
        if !Running
            throw StopRun("stopped")
        if (WinActive(S["Target"]) && AtHive())
            break
        if (S["Night"] != "Off" && A_TickCount - t0 > (A_TimeIdlePhysical > 60000 ? 4000 : 60000) && Running) {
            PausedMs += A_TickCount - t0
            return SafeHome("don't know the way home from " Stat.field)
        }
        if (A_TickCount - t0 > 1200000)
            throw StopRun("I stopped so you keep your pollen. Your bag is still full.")
    }
    PausedMs += A_TickCount - t0
    return AtHome := true
}
; Somebody bumped the camera while farming? Straighten it and find the right way again.
; ---- somebody spins the camera: then everything around the field jumps at once. We still have the picture from right before that,
; so turn until it looks like that again. Nothing else knows the way as surely, and we never lose our spot.
global Spun := 0, KnowSpot := -99999, DirAt := -99999
; The way the camera looks was proven a moment ago, and a new spin would have shown. So no doubts because of some odd edges
DirSure() => A_TickCount - DirAt < 60000
Band(scan0, stride) {                   ; the surroundings as 20 x 5 colors, pattern only
    k := windowHeight / 1009, x0 := windowWidth / 2 - 680 * k, y0 := 66 * k, cw := 68 * k, ch := 50 * k, out := [], sums := [0, 0, 0], squares := [0, 0, 0]
    loop 5 {
        row := A_Index - 1
        loop 20 {
            col := A_Index - 1, r := g := b := 0
            loop 6
                c := NumGet(scan0 + Round(y0 + (row + (Mod(A_Index, 2) ? 0.3 : 0.7)) * ch) * stride + Round(x0 + (col + (A_Index - 0.5) / 6) * cw) * 4, "uint")
                    , r += c >> 16 & 255, g += c >> 8 & 255, b += c & 255
            for i, v in [r, g, b]
                out.Push(v), sums[i] += v, squares[i] += v * v
        }
    }
    means := [], widths := []
    loop 3
        means.Push(sums[A_Index] / 100), widths.Push(Sqrt(Max(0, squares[A_Index] / 100 - means[A_Index] ** 2)) + 0.01)
    for i, v in out
        c := Mod(i - 1, 3) + 1, out[i] := (v - means[c]) / widths[c]
    return out
}
BandNow() {
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data)
    out := Band(scan0, stride)
    Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp)
    return out
}
SameBand(a, b) {
    sum := 0
    for i, v in a
        sum += v * b[i]
    return sum / a.Length
}
; the same, but we may have moved a few flowers in between, so the picture may have slid a bit
SlidBand(a, b) {
    best := -1
    for up in [0, -1, 1]
        loop 11 {
            slide := A_Index - 6, ab := aa := bb := 0
            loop 5 {
                row := A_Index - 1
                if (row + up < 0 || row + up > 4)
                    continue
                loop 20 - Abs(slide) {
                    col := A_Index - 1 + Max(0, -slide), i := (row * 20 + col) * 3, j := ((row + up) * 20 + col + slide) * 3
                    loop 3
                        p := a[i + A_Index], q := b[j + A_Index], ab += p * q, aa += p * p, bb += q * q
                }
            }
            best := Max(best, ab / Sqrt(aa * bb + 0.01) - Abs(slide) * 0.01 - Abs(up) * 0.02)
        }
    return best
}
WatchSpin(scan0, stride) {
    global Spun, CamTime
    static was := 0, at := 0, cam0 := -1, odd := 0
    now := A_TickCount
    if FlowersRule()
        return was := 0
    if (Checking || Hopping || Spun || Cam != RouteCam || was && now - at < 110)
        return                          ; the picture from before stays. We always turn back to where we were ourselves
    if OnMap()                          ; the flowers still fit, so nobody spun it. A mob in front of the camera looks like that too
        return (was := Band(scan0, stride), at := now, cam0 := Cam, odd := 0)
    view := Band(scan0, stride)
    if (was && cam0 = Cam && now - at < 6000) {
        same := SameBand(was, view)
        if (same < 0.45 && (now - at < 900 || SlidBand(was, view) < 0.45)) {
            if (++odd < 2 && same > 0.15)
                return                  ; one odd look can be a popup or a bee in front of us. Keep the old picture and look again
            Spun := was, was := 0, odd := 0, CamTime := 0
            return
        }
    }
    was := view, at := now, cam0 := Cam, odd := 0
}
Unspin() {                              ; true when it's sorted out
    global Spun, CamTime, CamChecked, Tracks, Target, Bump, KnowSpot, Quarter, DirAt
    want := Spun, Spun := 0, Status("Checking the direction"), Steer(""), Wait(120)
    fits := SlidBand(BandNow(), want)
    if (fits > 0.6)
        return (Quarter := false, CamTime := CamChecked := A_TickCount, true)
    y1 := ReadYaw()
    if (y1.sure >= 2.8 && Abs(y1.angle) >= 3)
        AlignCamera(), Wait(100)
    if FlowerFace()
        return (CamTime := CamChecked := A_TickCount, HoldMouse(), true)
    scores := [], best := 1, next := -9
    loop 4 {
        scores.Push(SlidBand(BandNow(), want))
        Turn(2), Wait(180)
    }
    for i, v in scores
        if (v > scores[best])
            best := i
    for i, v in scores
        if (i != best)
            next := Max(next, v)
    Log(Format("The view jumped. Looking around: {:.2f} {:.2f} {:.2f} {:.2f}", scores*))
    Target := 0, Tracks := [], Bump := 0, cam1 := Cam
    if (best = 1 && scores[1] >= 0.35 && scores[1] - next >= 0.1 && Abs(y1.angle) < 3)      ; a shove looks like that, no spin
        return (KnowSpot := CamTime := CamChecked := A_TickCount, HoldMouse(), true)
    if (scores[best] < 0.55 || scores[best] - next < 0.15)
        return (HoldMouse(), false)
    Turn(best = 4 ? -2 : (best - 1) * 2), Wait(150)
    Quarter := false, DirAt := A_TickCount
    global Cam := cam1                  ; our count never saw that spin
    KnowSpot := CamTime := CamChecked := A_TickCount, HoldMouse()
    Log("The camera got spun" (best > 1 || Abs(y1.angle) >= 3 ? ", turned it back" : ", but it's fine"))
    return true
}
CheckCamera(place) {
    global Checking := true
    try CheckCam(place)
    finally Checking := false
}
global Checking := false, OddView := false, ViewRest := 0, ViewPause := 30000
; It looked around and nothing was wrong, or it can't tell (night, a boss in the way). Ask less often from now on.
RestView() {
    global ViewRest, ViewPause
    ViewRest := A_TickCount + ViewPause, ViewPause := Min(600000, ViewPause * 2)
}
; With every picture, also while it runs from token to token: passing the middle, does it look the way it should?
WatchView() {
    global OddView, CamTime
    static strange := 0, looked := 0, oddTime := 0, field := "", want := ""
    out := Max(Abs(PosX), Abs(PosY))
    if (FlowersRule() || Here.HasProp("blind") || Checking || !CamTime || out > 3 || A_TickCount - looked < 300 || A_TickCount < ViewRest)
        return
    looked := A_TickCount
    if (field != Stat.field)
        field := Stat.field, want := KnownView(field), strange := 0
    if (want = "")
        return
    ; the known look is from the exact middle. The closer, the better it has to fit (turned around it still fits 0.36, the right way 0.56)
    fits := Alike(ViewNow(), want), odd := fits < (out < 2.2 ? 0.42 : 0.2)
    if (fits > 0.5)
        strange := 0, Garden().dir := true
    else if (odd && A_TickCount - oddTime > 1200)       ; two odd looks with a second between them. Right after a push one look proves nothing
        strange := oddTime && A_TickCount - oddTime < 30000 ? strange + 1 : 1, oddTime := A_TickCount
    if (strange >= 2)
        strange := 0, OddView := true, CamTime := 0
}
; It should be right at the edge, but there's grass going on. Once is a push. Again and again means the field lies differently
; than we think: the camera got turned.
WatchEdges() {
    global BigOff, CamTime, Quarter
    static swaps := 0, swapTime := 0
    static n := 0, events := [], rest := 0, pause := 12000
    if (FlowersRule() || Here.HasProp("blind") || Checking || !CamTime || OnMap() || A_TickCount < rest)
        return n := 0
    ; Both ends in sight, and together they make the width where the length should be (or the other way around): a quarter turn
    ends := LastSee[1].lines >= 6 && LastSee[2].lines >= 6 && Max(LastSee[1].off, LastSee[2].off) <= 0.5 ? LastSee[1].far + LastSee[2].far : 0
    tall := LastSee[3].lines >= 6 && LastSee[4].lines >= 6 && Max(LastSee[3].off, LastSee[4].off) <= 0.5 ? LastSee[3].far + LastSee[4].far : 0
    if (Abs(Here.long - Here.wide) >= 2.5) {
        swapped := ends && Abs(ends - 2 * Here.long) < 2.5 && Abs(ends - 2 * Here.wide) > 3.5 || tall && Abs(tall - 2 * Here.wide) < 2.5 && Abs(tall - 2 * Here.long) > 3.5
        right := ends && Abs(ends - 2 * Here.wide) < 2 || tall && Abs(tall - 2 * Here.long) < 2
        static rightAt := 0
        if right
            rightAt := A_TickCount
        if (right || A_TickCount - swapTime > 4000)
            swaps := 0
        swapped := swapped && A_TickCount - rightAt > 3000      ; just saw it lie the right way around? Then it still does
        if (swapped && !right && !DirSure() && ++swaps) {
            swapTime := A_TickCount
            if (swaps >= 14)
                return (swaps := 0, Quarter := true, CamTime := 0, Log("Length and width are swapped, so the camera got turned"))
        }
    }
    hit := false
    for way, d in Map("d", Here.wide - PosX, "a", Here.wide + PosX, "w", Here.long - PosY - (Here.HasProp("shade") ? Here.shade : 0))
        hit := hit || d < 1.7 && Grass.Has(way) && Grass[way] > 0.35
    n := hit ? n + 1 : 0
    if (n != 4)
        return
    while (events.Length && A_TickCount - events[1] > 20000)
        events.RemoveAt(1)
    if (!events.Length || A_TickCount - events[events.Length] > 1500)
        events.Push(A_TickCount)
    if (events.Length >= 3)
        events := [], BigOff := 99, CamTime := 0, rest := A_TickCount + pause, pause := Min(600000, pause * 2), Log("The edges aren't where they should be")
}
CheckCam(place) {
    global CamTime, Cam, RouteCam, PosX, PosY, FixCount, NoWayHome, Tracks, Target, Bump, CamChecked, BigOff, Quarter
    if Flower.turn
        return FlowerUnturn()
    if (OnMap() && (Garden().dir || !OddView)) {      ; the flowers fit, so the camera can't be turned
        global Spun := 0, OddView := false
        CamTime := CamChecked := A_TickCount, BigOff := 0, Quarter := false
        return
    }
    if FlowersRule() {
        global Spun := 0, OddView := false
        Quarter := false, BigOff := 0
        if (A_TickCount - CamTime < 2500)
            return
        CamTime := CamChecked := A_TickCount
        if (A_TickCount - Flower.at < 4000 || A_TickCount - GridAt < 400 && GridFit > 45)     ; rows still straight: then it could only be turned by a quarter, and the flowers see that themselves
            return
        loop 2 {                        ; really crooked, like when the mouse got dragged? Straighten it, then the flowers say which way it is
            y2 := ReadYaw()
            if (y2.sure < 3.4 || Abs(y2.angle) < 4 || A_Index = 2 && Abs(y2.angle - first2) > 3)
                return
            first2 := y2.angle, Steer(""), Wait(120)
        }
        Log("The camera got turned (" first2 " degrees). Straightening it")
        AlignCamera(), FlowerFace(), HoldMouse()
        return
    }
    if (Spun && Unspin())
        return
    if (A_TickCount - CamTime < 2500)
        return
    if Quarter
        return (CamTime := A_TickCount, Orient(place))
    if OddView
        return (OddView := false, CamTime := A_TickCount, RightWay(place, false, true))
    ; the flowers line up with us, so the camera can only be straight or turned by exactly a quarter
    ; or half way round. Then the edges are off by a lot. Where things hide the edges that says less, so not too often there
    static blindAt := 0
    if (A_TickCount - GridAt < 400 && GridFit > 45 && (BigOff <= 6 || place.HasProp("blind") && A_TickCount - blindAt < 20000))
        return (CamTime := CamChecked := A_TickCount, BigOff := 0)
    if place.HasProp("blind")
        blindAt := A_TickCount
    asked := !CamTime, CamTime := A_TickCount, was := 999
    global CamChecked := A_TickCount
    loop 2 {                            ; two looks that say the same, so a bubble or a bee can't fool it
        y1 := ReadYaw()
        if (y1.sure >= 2.8 && Abs(y1.angle) < 4 && asked)
            return !DirSure() && (BigOff > 6 || Quarter) ? RightWay(place, true) : BigOff := 0       ; a few flowers off is just a push
        if (y1.sure < (asked ? 2.8 : 3.4) || Abs(y1.angle) < 4 || was != 999 && Abs(y1.angle - was) > 3)
            return
        was := y1.angle, Steer(""), Wait(120)
    }
    if (Abs(was) >= 10 && StraightEdge())   ; flowers line up along the diagonals too. A straight edge of the field knows better
        return
    if (Abs(was) > 38) {                ; that's what the diagonals look like, so it has to prove it: straight edges after half a turn?
        static tried := 0
        if (A_TickCount - tried < 10000)
            return
        tried := A_TickCount, Turn(1), Wait(200)
        if !StraightEdge()
            return (Turn(-1), Wait(150), CamTime := A_TickCount, HoldMouse())
        Log("The camera was turned halfway to the side, fixed")
        return Orient(place)
    }
    Log("The camera got turned (" y1.angle " degrees). Fixing it")
    Status("Straightening the camera")
    if !AlignCamera()
        return
    if (Abs(was) <= 30 && KnownView(Stat.field) = "") {      ; a small turn, so it still looks the same way as before
        FixCount := -1, PosX := PosY := 0, Settle(), CamTime := CamChecked := A_TickCount, Tracks := [], Target := 0, Bump := 0
        return HoldMouse()
    }
    Orient(place)
}
; Flowers stand in a grid, so a quarter turn looks just as straight. The walls behind the field give it away.
; Only looks around when this direction doesn't look like the known one.
; If nothing looks familiar (night, a boss in the way), nothing changes.
RightWay(place, proof := false, odd := false) {        ; proof: the edges say so too, not just the look
    global CamTime, CamChecked, PosX, PosY, FixCount, NoWayHome, Tracks, Target, Bump, Cam, RouteCam
    static unsure := 0, tried := 0      ; one for each kind, so an odd look never holds up real proof
    if Quarter
        return Orient(place)
    if ((want := KnownView(Stat.field)) = "" || !odd && A_TickCount - (proof ? tried : unsure) < (proof ? 8000 : 60000))
        return true
    if (!odd && Alike(ViewNow(), want) > 0.25)
        return true
    if (Abs(place.long - place.wide) >= 2)     ; the shape tells the most here. With length and width swapped, the middle isn't the middle
        return (Orient(place, false, proof) ? 0 : RestView(), tried := unsure := A_TickCount, true)
    Status("Checking the direction"), ToMiddle(place)
    if Quarter
        return Orient(place)
    if (Alike(ViewNow(), want) > 0.45)      ; all fine
        return (RestView(), CamTime := CamChecked := A_TickCount, HoldMouse(), true)
    if !FaceKnownWay(Stat.field, false, 0.45) {
        if proof
            Orient(place, false, true), tried := A_TickCount
        else
            unsure := A_TickCount, RestView()
        CamTime := CamChecked := A_TickCount, HoldMouse()
        return true
    }
    if FacedWas
        return (RestView(), CamTime := CamChecked := A_TickCount, unsure := A_TickCount - 45000, HoldMouse(), true)
    Log("The camera was turned around, fixed")
    FixCount := -1, PosX := PosY := 0, Tracks := [], Target := 0, Bump := 0, Settle(), NoWayHome := false
    Cam := RouteCam := FieldCam(Stat.field), CamTime := CamChecked := A_TickCount
    HoldMouse()
    return true
}
ToMiddle(place) {
    global CamTime, CamChecked
    loop 7 {
        CamTime := A_TickCount, CamChecked := A_TickCount + 6000
        if (Abs(PosX) < 1 && Abs(PosY) < 1 || GoToSpot(0, 0, place) || Quarter)
            break
        ; Something big in the way looks like the end of the field. Go past it, on the side with more grass, and further every time
        if (A_Index < 2 || Abs(PosX) < 2 && Abs(PosY) < 2)
            continue
        sides := Abs(PosX) > Abs(PosY) ? ["w", "s"] : ["d", "a"], way := (Grass.Has(sides[1]) ? Grass[sides[1]] : 0) >= (Grass.Has(sides[2]) ? Grass[sides[2]] : 0) ? sides[1] : sides[2]
        loop 1 + A_Index {
            if (EdgeAhead(way) || Quarter)
                break
            Move(way, 1), LookAround()
        }
    }
    Steer(""), Wait(120), CamTime := CamChecked := A_TickCount
}
; Does an edge of the field run straight across or along the screen? Then the camera isn't turned (or by a quarter).
StraightEdge() {
    good := 0
    loop 4 {
        LookAround()
        for i, e in LastSee
            if (e.lines >= [8, 8, 7, 6][i]) {       ; nearly all lines of sight end in one straight row. Slanted, hardly two of them do
                good++
                break
            }
        Wait(40)
    }
    return good >= 3
}
; The camera is straight, but which of the four ways? First the shape of the field, then the look from the middle.
OtherWay(place) {
    other := {}
    for name, value in place.OwnProps()
        if (name != "blind" && name != "shade")
            other.%name% := value
    other.long := place.wide, other.wide := place.long
    return other
}
Orient(place, turned := true, proof := false) {          ; turned: do we know that it was? proof: the edges say something is wrong
    global CamTime, CamChecked, PosX, PosY, FixCount, NoWayHome, Tracks, Target, Bump, Cam, RouteCam, Quarter, BigOff, Here
    Status("Checking the direction"), Steer("")
    if (Garden().dir && FlowerFace())
        return (CamTime := CamChecked := A_TickCount, HoldMouse(), true)
    want := KnownView(Stat.field), known := false, long := Abs(place.long - place.wide) >= 2, turned := turned || Quarter
    if (!Quarter && !StraightEdge()) {      ; lined up with the diagonals instead of the rows?
        Turn(1), Wait(200)
        if !StraightEdge()
            Turn(-1), Wait(200)
        else
            turned := true, Log("It was lined up with the diagonals, fixed")
    }
    ; a jump as big as only swapped length and width can make counts too, when the edges can't tell
    huge := BigOff > 9 && Abs(BigOff - 2 * Abs(place.long - place.wide)) < 4, BigOff := 0
    if (Quarter || long && (Sideways(place) || huge && !SideVote))
        Turn(2), Wait(200), turned := true
    Quarter := false
    ; nothing was turned: then we still know where we are, and looking around once is enough
    Reset() => turned ? (FixCount := -1, PosX := PosY := 0, Tracks := [], Target := 0, Bump := 0, Settle()) : 0
    Reset()
    ; From the real middle the right way looks familiar. With length and width swapped, what we take for the middle is somewhere else
    ; and nothing looks familiar. So then once more with the field lying the other way
    flip := hinted := false
    if (want != "")
        loop 5 {
            lying := flip ? OtherWay(place) : place
            if (A_Index > 1 && !turned || flip)
                FixCount := -1, PosX := PosY := 0, Tracks := [], Target := 0, Bump := 0, Here := lying, Settle()
            try ToMiddle(lying)         ; turned halfway or not, the middle stays the middle
            finally Here := place
            if (Quarter && !flip) {
                Quarter := false, Log("Length and width are swapped, so the camera is a quarter turn off")
                Turn(2), Wait(200), turned := true, Reset()
                continue
            }
            Quarter := false
            if known := Alike(ViewNow(), want) > 0.45 {
                turned := turned || flip
                if flip
                    Reset()
                break
            }
            known := FaceKnownWay(Stat.field, false, 0.45)
            if known {
                turned := turned || flip || !FacedWas, Reset()
                break
            }
            if (!turned && !proof)
                break
            if (ViewHint > 1 && !hinted) {      ; one way looks a bit like it, the others not at all
                hinted := true, flip := false, Turn(ViewHint = 4 ? -2 : (ViewHint - 1) * 2), Wait(200), turned := true, Reset()
                continue
            }
            if (!flip && long && Sideways(place))        ; from this spot it may see more of it
                Turn(2), Wait(200), turned := true, Reset()
            else
                flip := !flip
        }
    if (flip && !known)
        FixCount := -1, PosX := PosY := 0, Settle()
    if !turned
        RestView()                      ; nothing was wrong
    else if known
        global ViewPause := 30000
    if (known || turned)
        NoWayHome := !known
    global DirAt := known ? A_TickCount : -99999
    if turned
        ForgetGarden()                  ; it was made the wrong way round
    if known
        Garden().dir := true
    Cam := RouteCam := FieldCam(Stat.field), CamTime := CamChecked := A_TickCount
    HoldMouse()
    return known
}
LoadYawCode() {
    global YawCode
    text := ""
    text .= "QVdFMdJBgejIAAAAQVZBVUUx7UFUSYnMVYnVV0SJz1aB75YAAAAx9lNIgeyoAAAATIuMJBABAABIi4QkGAEAAA8pdCQgTIucJCABAABMi7wkKA"
    text .= "EAAA8pfCQwRA8pRCRATYnORA8pTCRQRA8pVCRgRA8pXCRwRA8ppCSAAAAARA8prCSQAAAAZg8fhAAAAAAAZg/v9ol0JAgx0vIPKvZmkGYP78ny"
    text .= "DxBAOPIPEGAo8g8qyvJEDxBAMPJEDxBIGGYPKOjyDxB4EPIPWe5mQQ8o0fIPWdTyD1hoQPIPWcjyDxBAIPIPWEhIZg8o2PJED1jB8kEPWdjyD1"
    text .= "jaZg8o1/IPWdXyD17T8g9YEPIPLMqB+Q4BAAAPjp8AAADyQQ9ZwfJBD1ng8g9cxPIPWcfyD17D8g9YQAjyRA8syEE5yH56QYP5ZH50RDnPfm9B"
    text .= "gfo3SgAAf2ZED6/NQQHJTWPJQ4scjEUxyYnZD7b3wekQD7bJg8ESOfF9FQ+224PDEjnzD5zBQQ+cwQ+2yUEBzUljyvIPWu3yD1rJQYPCAfNBDx"
    text .= "Esi/NBDxGMi4A4AQBFiIwLAHECAA8fgAAAAACDwgGB+oAAAAAPhdn+//+LdCQIg8YBgf6SAAAAD4W2/v//SccHAAAAAE2J8UHHRwgAAAAAQYH6"
    text .= "nw8AAA+OzQEAAEFrzWRDjRSSweICOdEPjLoBAABmD+/kZg/v2/JEDxBIUEmNu0ANAwDyQQ8q3UiJfCQISI14UEUx7fJBDyri8kUPXMlNY8JIiX"
    text .= "wkEEmNjgAgAABBvEz///9BvrMAAAC+BAAAAEiNuIAAAADyD17cRIlUJBhEieJFieqJ1fIPELCAAAAAZkUPKNHyDxCoiAAAAMHlDIHFAABaAEhj"
    text .= "3Uhp27dgC7ZIwesgAevB/R/B+wop641rBYPDAg9I3YnVwfsCgeP/AwAA8kUPEATZ8g8QPNkx20SJVCQcTItsJBDyRQ8QbQBmQQ8o0WZBDyjJMd"
    text .= "LrLg8fgAAAAADyRA8QWHhIg8IB8kQPXNvyQQ9Zw/JFD1nc8g9YyPJBD1jTSTnQdH5mD+/AZkUP79vzRQ9anJOAOAEA80EPWgSThdsPhOAAAADy"
    text .= "D1nH8kUPWdjyQQ9Yw/JBD1nF8g9YxvIPWcXyRA8s0EGB4v8DAABBgLwTAHECAADyQw8QBNHyRg8QJNEPhXb////yD1nDSIPCAfJED1nj8g9cyP"
    text .= "JBD1zUSTnQdYLyD1nJSYPFEPIPWdLyD1jK8kQPWNFMOe8PhSL///9Ei1QkHIXbdXC7AQAAAOkF////RTHSDyh0JCAPKHwkMESJ0EQPKEQkQEQP"
    text .= "KEwkUEQPKFQkYEQPKFwkcEQPKKQkgAAAAEQPKKwkkAAAAEiBxKgAAABbXl9dQVxBXUFeQV/DDx9AAPJBD1nA8kQPWd/yQQ9cw+ka////iepFhd"
    text .= "J0N0E57HQLZkUPL5NgEAMAdnfyRQ8Rk2AQAwBBiRcB8kE51g+MNQEAAPJEDxBIUPJFD1zJ6Qj+//9BidWNrbcAAABBgcW0AAAAQQ9J7UyLbCQI"
    text .= "wf0CSGPt8kUPEVTtAEE51HQLZkUPL5NgEAMAdhryRQ8Rk2AQAwBmD+/A8g8qwvJBDxGDaBADAAHyQTnWfZlFidVEi1QkGEWF7Q+F9/7///JEDx"
    text .= "BIUL60AAAAukz///9Mi2QkCPJBDyyraBADAEG9aAEAAPJFD1zJKe5mQQ8oySnqiXQkGInWRYnu994PSPJBKfaB/rQAAABBD0/2g/4Yfg7yQQ8Q"
    text .= "BCTyD1/BZg8oyIPCBEmDxAg5VCQYdcnyD1hIeESNZfxBid2J3vJBDxCDYBADAPIPEJCQAAAARI11BPIPWdDyD17E8g9e0fIPWYCYAAAA8g9exP"
    text .= "IPLNJBiVcE8g8s0EGJVwjp2Pz//0SLVCQY6TD+//8="
    YawCode := LoadCode(text)
}
/*
(* Angle of the flower rows against the camera, from the picture. T: 1024 cosines then 1024 sines.
   k: W/2 H/2 F up cos sin back, sample step, first side, first ahead, scales[5], one, 1024.
   res: best angle in quarter degrees, how much better than any other angle x100, strength x10000. *)
__attribute__((ms_abi,section(".text.a"))) int yaw(const unsigned*px,int pitch,int W,int H,const double*T,const double*k,float*buf,int*res){
  int n=0,gr=0; float*S=buf,*A=buf+20000; unsigned char*G=(unsigned char*)(buf+40000);
  for(int i=0;i<146;i++)for(int j=0;j<128;j++){
    double sd=k[8]+k[7]*i,ah=k[9]+k[7]*j,D=k[6]+ah,z=D*k[4]+k[3]*k[5];
    int x=(int)(k[0]+k[2]*sd/z),y=(int)(k[1]+k[2]*(k[3]*k[4]-D*k[5])/z);
    if(x<=270||x>=W-200||y<=100||y>=H-150||n>=19000)continue;
    unsigned c=px[y*pitch+x];int R=c>>16&255,Gg=c>>8&255,B=c&255,g=Gg>R+18&&Gg>B+18;
    S[n]=(float)sd;A[n]=(float)ah;G[n]=g;gr+=g;n++;}
  res[0]=res[1]=res[2]=0; if(n<4000||gr*100<n*20)return 0;
  double mean=(double)gr/n; const double*C=T,*Sn=T+1024; double*E=(double*)(buf+50000);
  int bi=0;
  for(int pass=0;pass<2;pass++){
    int lo=pass?bi-4:-180,hi=pass?bi+4:179,st=pass?1:4;
    for(int q=lo;q<=hi;q+=st){
      (* q quarter degrees -> table index: 1024/1440 per quarter degree *)
      int a=((q+1440)*1024*4/1440+2)/4&1023; double c=C[a],s=Sn[a],e=k[10]-k[10];
      for(int w=0;w<2;w++)for(int p=0;p<3;p++){
        double re=k[10]-k[10],im=re,f=k[10+p*2];
        for(int i=0;i<n;i+=1){double u=w?S[i]*s+A[i]*c:S[i]*c-A[i]*s;int t=(int)((u*f+k[16])*k[17])&1023;
          if(G[i]){re+=C[t]*(k[15]-mean);im+=Sn[t]*(k[15]-mean);}else{re-=C[t]*mean;im-=Sn[t]*mean;}}
        e+=re*re+im*im;}
      if(!pass)E[(q+180)/4]=e;
      if(q==lo||e>E[100]){E[100]=e;if(pass)res[0]=q;else E[101]=q;}
    }
    if(!pass){bi=(int)E[101];double far=k[10]-k[10];
      for(int i=0;i<90;i++){int d=i*4-180-bi;if(d<0)d=-d;if(d>180)d=360-d;if(d>24&&E[i]>far)far=E[i];}
      res[1]=(int)(E[100]*k[18]/(far+k[15]));res[2]=(int)(E[100]/n*k[19]/n);}
  }
  return n;}
*/
