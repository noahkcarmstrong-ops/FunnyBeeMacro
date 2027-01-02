; Knows where you are by what's around the zone. It draws what the camera should see from every spot and in all four directions, straight
; from the map, and compares that with the screen. Flowers look the same on all sides, but no two sides have the same rocks and walls.
global Env := {code: 0, field: "", things: 0, n: 0, job: 0, votes: [], moved: [0, 0], at: -99999, next: 0, turn: 0, tmp: 0, spots: 0, size: ""}
EnvReady() {
    if (!Here || !ENV_MID.Has(Stat.field))
        return false
    if !Env.code
        Env.code := LoadEnvCode()
    if (Env.field != Stat.field) {
        z := ZoneThings(Stat.field), Env.field := Stat.field, Env.n := z.n, Env.things := Buffer(z.n * 88), EnvForget()
        DllCall(Env.code, "int", 0, "ptr", z.data, "int", z.n, "ptr", Env.things, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0)
        DllCall("GlobalFree", "ptr", z.data, "ptr"), Env.size := ""
    }
    if (Env.size != windowWidth "x" windowHeight "x" UiSize) {       ; the spots it looks at, past the game's own buttons
        Env.size := windowWidth "x" windowHeight "x" UiSize, u := UiSize, list := [], w := windowWidth, h := windowHeight
        loop 17
            loop (y := (20 + (A_Index - 1) * 55) * h / 1009, 24) {
                x := (40 + (A_Index - 1) * 80) * w / 1920
                if !(x < 270 * u && y < 650 * u || x < 600 * u && y < 160 * u || Abs(x - w / 2) < 310 * u && y < 70 * u || x > w - 200 * u && y > 380 * u && y < 600 * u || x > w - 380 * u && y > h - 229 * u
                    || Abs(x - w / 2 - 120 * u) < 400 * u && y > h - 149 * u || x > w - 120 * u && y < 160 * u || Abs(x - w / 2) < 130 * h / 1009 && Abs(y - h * 0.426) < 130 * h / 1009)
                    list.Push([Round(x), Round(y)])
            }
        Env.count := list.Length, Env.spots := Buffer(Env.count * 8), Env.tmp := Buffer((Env.count * Env.n * 3 + Env.count * 3) * 4)
        for i, p in list
            NumPut("int", p[1], "int", p[2], Env.spots, (i - 1) * 8)
    }
    return true
}
EnvForget() => (Env.job := 0, Env.votes := [], Env.next := 0, Env.turn := 0)
; What's on the screen right now, kept small. Working it out can then take a few pictures' time
EnvLook(scan0, stride, x, y) {
    ob := Buffer(Env.count * 20), p := Buffer(24)
    NumPut("int", stride // 4, "int", windowWidth, "int", windowHeight, p)
    DllCall(Env.code, "int", 1, "ptr", scan0, "int", Env.count, "ptr", ob, "ptr", Env.spots, "ptr", p, "ptr", 0, "ptr", 0, "ptr", 0)
    flat := DllCall(Env.code, "int", 3, "ptr", 0, "int", Env.count, "ptr", ob, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "int")
    return {ob: ob, differ: flat, x: x, y: y, c: Lens.c, s: Lens.s, f: Lens.f, up: GridUp, back: GridBack, moved: [Env.moved[1], Env.moved[2]], dir: 0, row: 0, best: [0, 0, 0, 0], rows: []}
}
; How well the map fits at nx x ny spots, in one of the four directions. Lower is better
EnvFit(job, dir, x0, y0, step, nx, ny) {
    static k := Buffer(136), p := Buffer(24), out := Buffer(8192)
    a := (FieldCam(Stat.field) + 2 * dir) * 0.785398163, m := ENV_MID[Stat.field]
    for i, v in [m[1], m[2], m[3], -Cos(a), -Sin(a), -Sin(a), Cos(a), job.c, job.s, job.f, windowWidth / 2, windowHeight / 2, x0, y0, step, job.up * 4 + 1.2, job.back * 4]
        NumPut("double", v, k, (i - 1) * 8)
    NumPut("int", 0, "int", 0, "int", 0, "int", Env.count, "int", nx, "int", ny, p)
    DllCall(Env.code, "int", 2, "ptr", Env.things, "int", Env.n, "ptr", job.ob, "ptr", Env.spots, "ptr", p, "ptr", k, "ptr", out, "ptr", Env.tmp)
    best := 0
    loop nx * ny
        if (!best || NumGet(out, (A_Index - 1) * 4, "float") < best.cost)
            best := {cost: NumGet(out, (A_Index - 1) * 4, "float"), x: x0 + Mod(A_Index - 1, nx) * step, y: y0 + (A_Index - 1) // nx * step, dir: dir, walls: NumGet(out, (nx * ny + A_Index - 1) * 4, "float")}
    best.side := 999                    ; the best one somewhere else in this row
    loop nx * ny
        if (Abs(x0 + Mod(A_Index - 1, nx) * step - best.x) > 2.5)
            best.side := Min(best.side, NumGet(out, (A_Index - 1) * 4, "float"))
    return best
}
; Works on it for so many milliseconds. True when it's done
EnvWork(job, ms := 99999) {
    t0 := NowMs()
    while (job.dir < 4) {
        wide := Mod(job.dir, 2) ? Here.long : Here.wide, long := Mod(job.dir, 2) ? Here.wide : Here.long
        b := EnvFit(job, job.dir, 0.5 - wide, 0.5 - long + 2 * job.row, 2, Floor(wide - 0.5) + 1, 1), old := job.best[job.dir + 1]
        if (!old || b.cost < old.cost)
            job.best[job.dir + 1] := b
        job.rows.Push(b)
        if (0.5 - long + 2 * ++job.row > long)
            job.dir++, job.row := 0
        if (job.dir < 4 && NowMs() - t0 > ms)
            return false
    }
    win := job.best[1], next := 999
    for b in job.best
        (b.cost < win.cost) && win := b
    for b in job.best
        (b.dir != win.dir) && next := Min(next, b.cost)
    far := win.side                     ; lead: how sure it is of the direction. spot: how sure of the place in the zone
    for b in job.rows
        if (b.dir = win.dir && Abs(b.y - win.y) > 2.5)
            far := Min(far, b.cost)
    job.spot := far - win.cost, job.lead := next - win.cost, job.win := EnvFit(job, win.dir, win.x - 1.5, win.y - 1.5, 0.5, 7, 7)
    return true
}
; From the camera's own left, right and ahead to the zone's
EnvTurned(dir, x, y) => dir = 1 ? [y, -x] : dir = 2 ? [-x, -y] : dir = 3 ? [-y, x] : [x, y]
; While farming: with every picture a little bit of work. It only does something when several pictures say the same
EnvWatch(scan0, stride, &x, &y) {
    if (Hopping || Tilt < 35 || Env.turn || !EnvReady())
        return
    if !Env.job {
        ; only while the flowers hold us in place. After a push we're off for a moment, and the flowers fix that themselves. This is about
        ; the flowers themselves being in the wrong spot
        if (A_TickCount > Env.next && A_TickCount - Flower.at < 40 && Garden().tiles >= 150)
            Env.job := EnvLook(scan0, stride, x, y)
        return
    }
    if !EnvWork(Env.job, EnvSure() ? 2 : 6)
        return
    job := Env.job, Env.job := 0, w := job.win, Env.next := A_TickCount + (A_TickCount - Env.at < 20000 ? 1200 : 0)
    if (job.lead < (w.dir ? 3 : 1.5) || w.cost > 56 || job.differ < 50 || job.spot < 2.5)
        return
    Env.votes.Push({dir: w.dir, x: w.x - job.x + job.moved[1], y: w.y - job.y + job.moved[2], at: A_TickCount})
    while (Env.votes.Length > 12 || A_TickCount - Env.votes[1].at > 30000)
        Env.votes.RemoveAt(1)
    me := Env.votes[Env.votes.Length], same := [], other := 0
    if (me.dir && TwoFaced())
        return Env.votes.Pop()
    for v in Env.votes
        if (v.dir = me.dir && Abs(v.x - me.x) < 1.3 && Abs(v.y - me.y) < 1.3)
            same.Push(v)
        else
            other++
    if (same.Length < 3 || same.Length < 2 * other)
        return
    dx := dy := 0
    for v in same
        dx += v.x / same.Length, dy += v.y / same.Length
    dx -= Env.moved[1], dy -= Env.moved[2]
    if me.dir {                         ; the camera looks the wrong way. CheckCam turns it back
        at := EnvTurned(me.dir, x + dx, y + dy), Env.turn := me.dir, Flower.turn := me.dir, Flower.spot := at
        global CamTime := 0
        return Log("The map says the camera is turned (" same.Length " pictures of " Env.votes.Length ")")
    }
    Env.at := A_TickCount, g := Garden()
    for i, d in [dx, dy] {
        least := 1.6                    ; one flower off is for the flowers themselves to sort out
        if (Abs(d) < least)
            continue
        by := Round(d), Log("The map says I'm " Abs(by) " tiles more to the " (i = 1 ? by > 0 ? "right" : "left" : by > 0 ? "front" : "back") " of " Stat.field)
        ShiftGarden(g, i, by), ShiftMe(i, by), g.exact[i] := false, g.full[i] := g.want[i] := g.same[i] := 0, i = 1 ? x += by : y += by
    }
}
; The map knew our spot a moment ago
EnvSure() => A_TickCount - Env.at < 20000
; Standing still: look now, and say which way the camera is turned (0 to 3) and where we are in the zone. 0 when it isn't sure
EnvNow() {
    if !Here
        return 0
    Steer(""), last := 0
    loop 3 {
        LookAround()
        if (A_TickCount - GridAt > 300 || !EnvReady())
            continue
        UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
        Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data), job := EnvLook(scan0, stride, PosX, PosY)
        Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp), EnvWork(job), w := job.win
        if (w.cost > 56 || job.lead < (w.dir ? 3 : 1.5) || job.differ < 50)       ; fog, or nothing around that says anything
            continue
        ; turning the camera for nothing is the worst mistake, so for that it always has to see it twice
        if (!w.dir && job.lead >= 5 || last && last.dir = w.dir && Abs(last.x - w.x) < 1.6 && Abs(last.y - w.y) < 1.6) {
            at := EnvTurned(w.dir, w.x, w.y)
            return {dir: w.dir, x: at[1], y: at[2], lead: job.lead, spot: job.spot, cost: w.cost}
        }
        last := w
    }
    return 0
}
; Make it right: camera and spot. True when the map could tell
; In some zones both ends look alike to the map. Found out once, then it's never asked for the direction there again, only for the spot
TwoFaced() {
    static field := "", both := false, at := 0
    if (field != Stat.field || A_TickCount - at > 20000)
        field := Stat.field, at := A_TickCount, both := IniRead(INI, "TwoFaced", field, "") != ""
    return both
}
EnvPlace(why) {
    global PosX, PosY, CamTime, CamChecked, Tracks, Target, Bump
    e := EnvNow()
    if !e                               ; under a giant mushroom or with a boss in the way: step aside and look again
        for keys in ["s", "d", "w", "a"] {
            if EdgeAhead(keys)
                continue
            Move(keys, 4), Steer(""), Wait(60)
            if (e := EnvNow())
                break
        }
    if !e
        return (Log(why ": the map can't tell where this is"), false)
    if (e.dir && TwoFaced() && why = "Landed")          ; we came here step by step, so we know which way we look
        return (EnvForget(), Log(why ": the map can't tell both ends of " Stat.field " apart, keeping the direction"), false)
    Log(Format("{}: the map says {:.1f}, {:.1f} in {}{} (direction sure by {:.1f}, spot by {:.1f})", why, e.x, e.y, Stat.field, e.dir ? ", camera turned " e.dir * 90 " degrees" : "", e.lead, e.spot))
    known := e.spot >= 2.5
    if e.dir {
        was := Cam, clicks := e.dir = 1 ? -2 : e.dir = 2 ? 4 : 2, Turn(clicks), Wait(150)
        global Cam := was
        ; Look again. In Sunflower both ends look alike: it said "turned around", and after turning it said so again. Then it was right before
        again := EnvNow()
        if (!again || again.dir) {
            Turn(-clicks), Wait(150), Cam := was, EnvForget(), again && IniWrite(A_Now, INI, "TwoFaced", Stat.field)
            return (Log("The map " (again ? "says turned again after turning" : "can't confirm that") ", so the camera was right. Turned back"), false)
        }
        e := again, known := e.spot >= 2.5, turned := true
    }
    if (IsSet(turned) || known && (Abs(e.x - PosX) > 1.2 || Abs(e.y - PosY) > 1.2)) {
        ForgetGarden()                  ; what it learned with the wrong spot in mind is no good
        PosX := e.x, PosY := e.y, Tracks := [], Target := 0, Bump := 0
    }
    EnvForget(), CamTime := CamChecked := A_TickCount
    if known
        Env.at := A_TickCount
    if (!IsSet(turned) && !FileExist("pictures\from your game\" Stat.field ".png")) {      ; the picture on this zone's card
        UpdateWindow(), bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight), ZoneShot(Stat.field, bmp), Gdip_DisposeImage(bmp)
    }
    global DirAt := A_TickCount, KnowSpot := A_TickCount
    return true
}
