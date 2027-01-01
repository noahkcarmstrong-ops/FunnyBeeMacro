; Solid things in the zones: giant flowers, bamboo, rocks, walls. It notices that it's pushing against something because the
; picture stands still while the keys are down, remembers the spot for that zone, and walks around it from then on.
global Solids := Map(), Bump := 0, BumpTime := 0

SolidsOf(name) {
    if Solids.Has(name)
        return Solids[name]
    list := []
    loop parse IniRead(INI, "Solid", name, ""), ";" {
        p := StrSplit(A_LoopField, ",")
        if (p.Length = 3 && IsNumber(p[1]) && IsNumber(p[2]))
            list.Push({x: Number(p[1]), y: Number(p[2]), r: 0.9, hits: Integer(p[3]), at: 0})
    }
    if SCENE.Has(name)                  ; and what the map says is solid
        for r, row in rows := StrSplit(SCENE[name], "|")
            loop parse row
                if (A_LoopField = "x")
                    list.Push({x: A_Index - 0.5 - StrLen(row) / 2, y: rows.Length / 2 - r + 0.5, r: 0.7, hits: 99, at: 0})
    return Solids[name] := list
}
; Once could be another player or a mistake, so that is forgotten after 3 minutes. Twice is kept for good.
NoteSolid(name, x, y) {
    list := SolidsOf(name)
    for s in list
        if (Sqrt((s.x - x) ** 2 + (s.y - y) ** 2) < s.r + 0.8) {
            s.hits++, s.at := A_TickCount
            if (s.r = 0.9)
                s.x += (x - s.x) * 0.3, s.y += (y - s.y) * 0.3
            return SaveSolids(name)
        }
    list.Push({x: x, y: y, r: 0.9, hits: 1, at: A_TickCount})
}
SaveSolids(name) {
    text := "", n := 0
    for s in SolidsOf(name)
        if (s.hits >= 2 && s.r = 0.9 && ++n <= 24)
            text .= (text = "" ? "" : ";") Round(s.x, 1) "," Round(s.y, 1) "," Min(99, s.hits)
    IniWrite text, INI, "Solid", name
}
IsSolid(s) => s.hits >= 2 || A_TickCount - s.at < 180000
; Can't be reached, because something solid is on it.
InSolid(x, y, room := 0.3) {
    for s in SolidsOf(Stat.field)
        if (IsSolid(s) && Sqrt((s.x - x) ** 2 + (s.y - y) ** 2) < s.r + room)
            return s
    return 0
}
; Where to walk first to get to that spot: the spot itself, or a point next to whatever is in the way.
Around(x, y) {
    best := 0, near := 99, dx := x - PosX, dy := y - PosY, far := Sqrt(dx * dx + dy * dy)
    if (far < 0.8)
        return [x, y]
    for s in SolidsOf(Stat.field) {
        if !IsSolid(s)
            continue
        along := ((s.x - PosX) * dx + (s.y - PosY) * dy) / far          ; how far along the way it is, and how far beside it
        side := ((s.x - PosX) * dy - (s.y - PosY) * dx) / far
        if (along > 0 && along < far && Abs(side) < s.r + 0.5 && along < near)
            best := s, near := along, off := side
    }
    if !best
        return [x, y]
    room := best.r + 1.1
    ; past it on the side that's shorter, unless that is outside the field
    for way in (off > 0 ? [-1, 1] : [1, -1]) {
        wx := best.x + way * dy / far * room, wy := best.y - way * dx / far * room
        if (Here && Abs(wx) < Here.wide * 0.88 && Abs(wy) < Here.long * 0.88)
            return [wx, wy]
    }
    return [x, y]
}

; Called with every picture. Compares it with the one from a third of a second ago: walking changes most of it, pushing
; against a wall nearly nothing. Never with the last one, because on a slow PC two pictures in a row can be the same.
WatchBump(scan0, stride) {
    global Bump
    static old := [], keys := "", turned := 0, since := 0, sx := 0, sy := 0, atX := 0, atY := 0, moving := 0.5, seen := 0
    if (Dirs != keys)
        old := [], keys := Dirs, since := 0
    if (Dirs = "" || Bump)
        return
    vals := [], x0 := windowWidth * 18 // 100, wide := windowWidth * 62 // 100, y0 := windowHeight * 18 // 100, tall := windowHeight * 64 // 100, t := NowMs()
    loop 180
        c := NumGet(scan0 + (y0 + Mod(A_Index * 61 + A_Index // 7, tall)) * stride + (x0 + Mod(A_Index * 397, wide)) * 4, "uint")
            , vals.Push((c >> 16 & 255) + (c >> 8 & 255) * 2 + (c & 255))
    old.Push({t: t, v: vals, x: OdoX, y: OdoY, realX: PosX, realY: PosY})
    while (old.Length > 2 && t - old[2].t >= 330)
        old.RemoveAt(1)
    ref := old[1], went := Abs(OdoX - ref.x) + Abs(OdoY - ref.y)
    if (t - ref.t < 330 || t - ref.t > 900 || went < 1)
        return
    changed := 0
    loop 180
        changed += Abs(vals[A_Index] - ref.v[A_Index]) > 60
    if (changed < 3)                    ; nothing moves at all, not even a bee: the game is hanging, not us
        return since := 0
    share := changed / 180
    if (seen < 25 || share >= moving * 0.4) {       ; first learn how much changes here when we do walk
        moving := seen < 25 ? (moving * seen + share) / (seen + 1) : moving * 0.96 + share * 0.04, seen++, since := 0
        return
    }
    if !since
        return (since := t, sx := ref.x, sy := ref.y, atX := ref.realX, atY := ref.realY)
    if (t - since > 350 && Abs(OdoX - sx) + Abs(OdoY - sy) > 2)
        Bump := {keys: Dirs, x: atX, y: atY}, since := 0, old := []
}
; Stuck against something: we didn't really get those last steps. Remember it, step back and go around.
Unstick() {
    global Bump, BumpTime, PosX, PosY, Target
    static again := 0
    b := Bump, Bump := 0
    PosX := b.x, PosY := b.y           ; where we were when it began: none of the steps since then were real
    x := (InStr(b.keys, "d") ? 1 : 0) - (InStr(b.keys, "a") ? 1 : 0), y := (InStr(b.keys, "w") ? 1 : 0) - (InStr(b.keys, "s") ? 1 : 0)
    if (x && y)
        x *= 0.7071, y *= 0.7071
    NoteSolid(Stat.field, PosX + x * 1.3, PosY + y * 1.3)
    again := A_TickCount - BumpTime < 6000 ? again + 1 : 0, BumpTime := A_TickCount
    Log("Something solid in " Stat.field " at " Round(PosX + x * 1.3, 1) ", " Round(PosY + y * 1.3, 1) ". Going around")
    if Target
        Target.tries++, Target := 0
    back := TowardKeys(-x, -y)
    ; sideways toward the middle of the field, and the other way when that didn't help
    side := x * PosY - y * PosX > 0 ? 1 : -1
    if Mod(again, 2)
        side := -side
    Steer(back)
    if (again >= 2)
        Tap("space", 80)
    Walk(1.1)
    if !Leaving(TowardKeys(-y * side, x * side), Here)
        Steer(TowardKeys(-y * side, x * side)), Walk(1.6 + Min(3, again))
    Track(0)
}
