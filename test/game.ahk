; A small pretend Bee Swarm field to test the macro in. See zones.sh.
#Requires AutoHotkey v2.0
#SingleInstance Off
#Include lib\Gdip_All.ahk
#Include lib\Map.ahk
#Include lib\EnvMap.ahk
LoadCode(text) {
    size := 0, DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", 0, "uint*", &size, "ptr", 0, "ptr", 0), code := DllCall("GlobalAlloc", "uint", 0, "ptr", size, "ptr")
    DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", code, "uint*", &size, "ptr", 0, "ptr", 0), DllCall("VirtualProtect", "ptr", code, "ptr", size, "uint", 0x40, "uint*", 0)
    return code
}
OnError((e, m) => (FileAppend(e.Message " " e.Extra " line " e.Line "`n", "gameerr.txt"), 1))
token := Gdip_Startup()
field := A_Args[1], factor := Number(A_Args[2]), pl := PLACES[field], X := Number(A_Args[3]), Y := Number(A_Args[4])
L0 := pl.long, W0 := pl.wide, pitch := 23.0, lostT := 0, got := 0, out := 0, worst := 0, W := 1920, H := 1009, F := H * 0.71407
g := Gui("-Caption -DPIScale", "FakeRoblox"), g.BackColor := "8090A0", g.Show("x0 y0 w" W " h" H)
hdc := DllCall("GetDC", "ptr", g.Hwnd, "ptr"), mdc := CreateCompatibleDC(hdc), hbm := CreateDIBSection(W, H, hdc, 32, &Bits9 := 0), SelectObject(mdc, hbm)
gfx := Gdip_GraphicsFromHDC(mdc)
B := Map()
for n, c in Map("sky", 0xffa0d8f0, "rock", 0xff505058, "grass", 0xff3b9046, "bee", 0xffe8c040, "me", 0xff1030e0, "tok", 0xfff0f0f0, "tabby", 0xffc87818, "blk", 0xff101010, "red", 0xffd01818, "blue", 0xff3050e0, "sel", 0xff2a2a30, "gold", 0xffeebb35, "lime", 0xff20e050, "dkblk", 0xff080808, "fig", 0xff909498, "patch", 0xfff2f4f4, "num", 0xffe06050)
    B[n] := Gdip_BrushCreateSolid(c)
Here := pl, PosX := PosY := 0, Stat := {field: field}
#Include lib\Scene.ahk
Giants := Map("Rose", [[-3, 8]], "Mushroom", [[-9, -4], [7, 4]], "Spider", [[5, 3]])        ; giant roses and mushrooms that cover the whole view
Snow := []
loop 70
    Snow.Push([Random(-Round(pl.wide), Round(pl.wide)) + 0.5, pl.long + Random(0, 6) + 0.5])
Eaten := Map(), Kinds := []                       ; like in the real game: random on every server, but it stays that way
loop 50 * 50
    n9 := Random(1, 100), Kinds.Push(n9 <= 30 ? "tok" : n9 <= 65 || EnvGet("REDF") ? "red" : "blue")
fakes := []
mobX := -4, mobY := 9, hits := 0, hitT := 0, hpMe := 1, HX := EnvGet("MOB"), Bg := Gdip_BrushCreateSolid(0xff1fe846), Bd := Gdip_BrushCreateSolid(0xff6a131b), Bh := Gdip_BrushCreateSolid(0xff19fd6c), WhiteB := Gdip_BrushCreateSolid(0xffffffff)
loop 6
    fakes.Push({k: "num", x: 0, y: 0, up: 0, t: 0})
loop 8
    fakes.Push({k: "bee", x: 0, y: 0, up: 0, t: 0})
loop 10
    fakes.Push({k: "patch", x: Round(Random(-pl.wide * 700, pl.wide * 700) / 1000), y: Round(Random(-pl.long * 700, pl.long * 700) / 1000), up: 0, t: 0})
toks := []
loop 7
    toks.Push(NewTok())
last := A_TickCount, shove := A_TickCount + 9000, keyT := Map("PgDn", 0, "PgUp", 0), t0 := A_TickCount
vx := vy := 0, yaw := 0, turns := [], solids := [], bumps := 0, mouseX := 0, wild := 0, seenErr := 0
loop parse EnvGet("YAWAT"), ";"
    InStr(A_LoopField, ",") && turns.Push([Number(StrSplit(A_LoopField, ",")[1]), Number(StrSplit(A_LoopField, ",")[2])])
loop parse EnvGet("SOLID"), ";"
    InStr(A_LoopField, ",") && solids.Push(StrSplit(A_LoopField, ","))
loop Round(2 * pl.long) {                       ; the real solid things of this zone
    y9 := A_Index - 0.5 - pl.long
    loop Round(2 * pl.wide)
        if (SceneAt(x9 := A_Index - 0.5 - pl.wide, y9) = "x")
            solids.Push([x9, y9, 0.5])
}
for n, c in Map("w1", 0xff7a4fb0, "w2", 0xffb07a30, "w3", 0xff2f6f8f, "w4", 0xff8f3030, "big", 0xff2038d8, "eye", 0xffb09030)
    B[n] := Gdip_BrushCreateSolid(c)
; what stands around this zone in the real game, from the map
EnvCode := LoadEnvCode(), Things := ZoneThings(field), EnvParts := Buffer(Things.n * 88), EW := 96, EH := 51, EnvPx := Buffer(EW * EH * 4), EnvCam := 16
DllCall(EnvCode, "int", 0, "ptr", Things.data, "int", Things.n, "ptr", EnvParts, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0, "ptr", 0)
for step9 in HOMES[field]
    if RegExMatch(step9, "^turn (-?\d+)$", &m9)
        EnvCam -= Integer(m9[1])
DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", EW, "int", EH, "int", EW * 4, "int", 0x26200A, "ptr", EnvPx, "ptr*", &EnvBmp := 0)
SetTimer Frame, 25
OnMessage(0x204, (w, l, *) => Drag(l, 0)), OnMessage(0x200, (w, l, *) => (w & 2) && Drag(l, 1))
OnMessage(0x100, (w, l, *) => KeyIn(w, l))
return
DrawAround() {
    static k := Buffer(14 * 8), p := Buffer(12)
    a := EnvCam * 0.785398163, th := yaw * 0.0174533, c := Cos(pitch * 0.0174533), s := Sin(pitch * 0.0174533), m := ENV_MID[field]
    R := [-Cos(a), -Sin(a)], A1 := [-Sin(a), Cos(a)]        ; the zone's own right and ahead, in the world
    Rx := R[1] * Cos(th) - A1[1] * Sin(th), Rz := R[2] * Cos(th) - A1[2] * Sin(th), Fx := R[1] * Sin(th) + A1[1] * Cos(th), Fz := R[2] * Sin(th) + A1[2] * Cos(th)
    cx := m[1] + 4 * (X * R[1] + Y * A1[1]) - 58.4 * c * Fx, cz := m[3] + 4 * (X * R[2] + Y * A1[2]) - 58.4 * c * Fz, u := W / 2 / F, v := H / 2 / F
    for i, n in [cx, m[2] + 4.8 + 58.4 * s, cz, c * Fx, -s, c * Fz, u * Rx, 0, u * Rz, v * s * Fx, v * c, v * s * Fz, m[1], m[3]]
        NumPut("double", n, k, (i - 1) * 8)
    NumPut("int", EW, "int", EH, p), DllCall(EnvCode, "int", 4, "ptr", EnvParts, "int", Things.n, "ptr", EnvPx, "ptr", 0, "ptr", p, "ptr", k, "ptr", 0, "ptr", 0)
    NumPut("int", W, "int", H, "int", EH, p)
    DllCall("gdiplus\GdipFlush", "ptr", gfx, "int", 1), DllCall(EnvCode, "int", 5, "ptr", EnvPx, "int", EW, "ptr", Bits9, "ptr", 0, "ptr", p, "ptr", 0, "ptr", 0, "ptr", 0)
}
Drag(l, turn) {
    global yaw, mouseX
    x1 := (l & 0xFFFF) << 48 >> 48, turn && (yaw += (x1 - mouseX) * 0.3), mouseX := x1
}
KeyIn(w, l) {
    global pitch, yaw
    if (w = 0xBE)
        yaw += 45
    if (w = 0xBC)
        yaw -= 45
    if (w = 0x31)
        FileAppend(field " " Round(X, 1) "," Round(Y, 1) "`n", "sprink.txt")
    if (w = 0x22)
        pitch := EnvGet("REV") ? Max(-80, pitch - 15) : Min(80, pitch + 15)
    if (w = 0x21)
        pitch := EnvGet("REV") ? Min(80, pitch + 15) : Max(-80, pitch - 15)
}
; numbers that float up, bees that wander, and white patches
Disc(t) {
    if !(z := Pt(t.x, t.y, &tx, &ty, 0.7))
        return
    u := F / z, sp1 := Abs(Cos((A_TickCount + t.seed) / 700)), rx := u * (0.16 + 0.5 * sp1), ry := u * 0.55
    rx := ry * (0.35 + 0.65 * sp1), Dots.Push(Round(tx), Round(ty), Round(rx * 2), Round(ry * 2), Mod(t.seed, 18))
    main := t.tab ? "blk" : t.k = 1 ? "gold" : t.k = 2 ? "lime" : t.k = 3 ? "dkblk" : "tok"
    Gdip_FillEllipse(gfx, B[main], tx - rx, ty - ry, rx * 2, ry * 2)
    if t.tab
        loop 5
            Gdip_FillEllipse(gfx, B["tabby"], tx - rx * 0.8 + (A_Index - 1) * rx * 0.32, ty - ry * 0.6, rx * 0.17, ry * 1.2)
    else if (t.k = 2)
        Gdip_FillEllipse(gfx, B["tok"], tx - rx * 0.6, ty - ry * 0.6, rx * 1.2, ry * 1.2), Gdip_FillEllipse(gfx, B["lime"], tx - rx * 0.3, ty - ry * 0.4, rx * 0.6, ry * 0.8)
    else if (t.k = 4)
        Gdip_FillEllipse(gfx, B["fig"], tx - rx * 0.5, ty - ry * 0.7, rx, ry * 1.4)
}
NewTok() {
    loop                                        ; never inside something solid
        t8 := NewTok1()
    until SceneAt(t8.x, t8.y) != "x"
    return t8
}
NewTok1() => {seed: Random(0, 5000), k: Random(1, 4), x: Random(-pl.wide * 600, pl.wide * 600) / 1000, y: Random(-pl.long * 600, pl.long * 600) / 1000, tab: Random(1, 6) = 1, until: A_TickCount + Random(7000, 12000)}
Pt(wx, wy, &px, &py, up := 0) {
    th := yaw * 0.0174533, rx := (wx - X) * Cos(th) - (wy - Y) * Sin(th), ry := (wx - X) * Sin(th) + (wy - Y) * Cos(th)
    a := pitch * 0.0174533, c := Cos(a), s := Sin(a), hh := 0.9 + 14.6 * s - up, d := 14.6 * c + ry, z := d * c + hh * s
    if (z < 0.6)
        return 0
    px := W / 2 + F * rx / z, py := H / 2 + F * (hh * c - d * s) / z
    return z
}
; a flat shape in the world, cut off where it goes behind the camera
Shape(brush, pts) {
    out := [], n := pts.Length
    loop n {
        p := pts[A_Index], q := pts[Mod(A_Index, n) + 1], zp := Depth(p*), zq := Depth(q*)
        px := py := ""
        if (zp >= 0.8)
            Pt(p[1], p[2], &px, &py, p[3]), IsNumber(px) && out.Push([px, py])
        if ((zp >= 0.8) != (zq >= 0.8))
            k := (0.8 - zp) / (zq - zp), Pt(p[1] + (q[1] - p[1]) * k, p[2] + (q[2] - p[2]) * k, &px, &py, p[3] + (q[3] - p[3]) * k), IsNumber(px) && out.Push([px, py])
    }
    if (out.Length > 2)
        Gdip_FillPolygon(gfx, brush, out)
}
Depth(wx, wy, up) {
    th := yaw * 0.0174533, ry := (wx - X) * Sin(th) + (wy - Y) * Cos(th), a := pitch * 0.0174533
    return (14.6 * Cos(a) + ry) * Cos(a) + (0.9 + 14.6 * Sin(a) - up) * Sin(a)
}
Frame() {
    global Dots := []
    global X, Y, last, shove, got, out, worst, vx, vy, lostT
    now := A_TickCount, dt := (now - last) / 1000, last := now
    sx := GetKeyState("sc020", "P") - GetKeyState("sc01E", "P"), sy := GetKeyState("sc011", "P") - GetKeyState("sc01F", "P")
    global born
    IsSet(born) || born := now
    bearOn := EnvGet("BEARX") && now - born > 16000 && now - born < 34000      ; BEARX
    sp := 28.6 / 4 * factor * (bearOn ? Number(EnvGet("BEARX")) : 1) * (sx && sy ? 0.7071 : 1)
    global yaw, bumps, mouseX
    for t9 in turns
        if (now - t0 > t9[1])
            yaw += t9[2], t9[1] := 9999999
    th := yaw * 0.0174533, mx9 := sx * Cos(th) + sy * Sin(th), my9 := sy * Cos(th) - sx * Sin(th)
    X += mx9 * sp * dt, Y += my9 * sp * dt
    for o9 in solids {
        ex := X - o9[1], ey := Y - o9[2], r9 := o9[3] + 0.3       ; square on purpose: no sliding around it for free
        if (Abs(ex) < r9 && Abs(ey) < r9) {
            bumps += (sx || sy) ? 1 : 0
            if (Abs(ex) > Abs(ey))
                X := o9[1] + (ex > 0 ? r9 : -r9)
            else
                Y := o9[2] + (ey > 0 ? r9 : -r9)
        }
    }
    if (now > shove)
        shove := now + 9000, an := Random(0, 628) / 100, shv := Number(EnvGet("SHOVE") || 3), X := Max(-pl.wide+1,Min(pl.wide-1,X + shv * Cos(an))), Y := Max(-pl.long+1,Min(pl.long-1,Y + shv * Sin(an)))
    ; the character is about a flower wide: standing on the last row isn't outside, and half a flower over is only a warning
    loop 9 {                            ; the bear eats what's around it
        i9 := Floor(Y + L0 + Mod(A_Index - 1, 3)), a9 := Floor(X + W0 + (A_Index - 1) // 3)
        if (Random(1, 60) = 1 && i9 >= 1 && a9 >= 1 && a9 <= 50)
            Eaten[(i9 - 1) * 50 + a9] := now
    }
    over := Max(Abs(X) - pl.wide, Abs(Y) - pl.long), off := over > 1.5 ? 100 : over > 0.5 ? 1 : 0
    out += off, worst := Max(worst, Abs(X) / pl.wide, Abs(Y) / pl.long)
    Gdip_FillRectangle(gfx, B["rock"], 0, 0, W, H)
    a := pitch * 0.0174533, hor := H / 2 - F * Tan(a)
    if (hor > 0)
        Gdip_FillRectangle(gfx, B["sky"], 0, 0, W, hor)
    L9 := pl.long, W9 := pl.wide
    cut9 := pl.HasProp("round") ? [[8, 0], [4, 2], [2, 4], [0, 8]] : [[0, 0]], ring := []
    for s9 in [[-1, -1, 0], [1, -1, 1], [1, 1, 0], [-1, 1, 1]]
        loop cut9.Length
            c9 := cut9[s9[3] ? A_Index : cut9.Length + 1 - A_Index], ring.Push([s9[1] * (W9 - c9[1]), s9[2] * (L9 - c9[2]), 0])
    Shape(B["grass"], ring)
    if pl.HasProp("shade")
        Shape(B["blk"], [[-W9, L9 - pl.shade, 0], [W9, L9 - pl.shade, 0], [W9, L9, 0], [-W9, L9, 0]])
    sq := Sin(a)
    loop Round(L9 * 2) {
        fy := -L9 + A_Index - 0.5, i9 := A_Index
        loop Round(W9 * 2) {
            if (cut9.Length > 1 && ((-W9 + A_Index - 0.5) / W9) ** 2 + (fy / L9) ** 2 > 1.1)
                continue
            if (!(z := Pt(-W9 + A_Index - 0.5, fy, &qx, &qy)) || qx < -30 || qx > W + 30 || qy < -20 || qy > H + 20)
                continue
            r := F / z * 0.27, at9 := (i9 - 1) * 50 + A_Index
            if (Eaten.Has(at9) && now - Eaten[at9] < 25000) {
                h9 := F / z * 0.5, Gdip_FillRectangle(gfx, B["patch"], qx - h9, qy - h9 * sq, h9 * 2, h9 * 2 * sq)
                continue
            }
            Gdip_FillEllipse(gfx, B[fy > L9 - (pl.HasProp("shade") ? pl.shade : 0) ? "dkblk" : Kinds[(i9 - 1) * 50 + A_Index]], qx - r, qy - r * sq, r * 2, r * 2 * sq)
        }
    }
    DrawAround()
    for fk in fakes
        if (fk.k = "patch" && Pt(fk.x - 0.5, fk.y + 0.5, &p1, &p2) && Pt(fk.x + 0.5, fk.y - 0.5, &p3, &p4) && p4 > p2)
            Gdip_FillRectangle(gfx, B["patch"], p1, p2, p3 - p1, p4 - p2)
    for i, t in toks {
        if (Sqrt((t.x - X) ** 2 + (t.y - Y) ** 2) < 1.1)
            got++, toks[i] := t := NewTok()
        else if (now > t.until)
            lostT++, toks[i] := t := NewTok()
        Disc(t)
    }
    for fk in fakes {
        if (fk.k != "patch" && now > fk.t)
            fk.t := now + (fk.k = "num" ? 1100 : 3000), fk.born := now, fk.x := X + Random(-60, 60) / 10, fk.y := Y + Random(-50, 50) / 10, fk.vx := Random(-30, 30) / 10, fk.vy := Random(-30, 30) / 10
        if (fk.k = "bee")
            fk.x += fk.vx * dt, fk.y += fk.vy * dt
        if !(z := Pt(fk.x, fk.y, &tx, &ty, fk.k = "num" ? 1 + (now - fk.born) / 500 : fk.k = "bee" ? 0.7 : 0))
            continue
        u := F / z
        if (fk.k = "num")
            Gdip_FillRectangle(gfx, B["num"], tx - 30, ty - 9, 60, 18)
        else if (fk.k = "bee")
            Gdip_FillRectangle(gfx, B[Mod(A_Index, 2) ? "bee" : "blk"], tx - u * 0.18, ty - u * 0.18, u * 0.36, u * 0.36)
    }
    for o9 in solids {
        r9 := Number(o9[3])
        if ((z := Pt(o9[1], o9[2], &tx, &ty, 2.2)) && z > 2)
            u := F / z, Gdip_FillEllipse(gfx, B["big"], tx - u * r9 * 1.5, ty - u * r9 * 1.3, u * r9 * 3, u * r9 * 2.6), Gdip_FillEllipse(gfx, B["eye"], tx - u * r9 * 0.4, ty - u * r9 * 0.4, u * r9 * 0.8, u * r9 * 0.8)
    }
    if HX {
        global mobX, mobY, hits, hitT, hpMe
        ddx := X - mobX, ddy := Y - mobY, dd := Max(0.01, Sqrt(ddx ** 2 + ddy ** 2)), ms := Number(HX) * dt
        static gx := 0, gy := 0, BOSS := EnvGet("BOSS"), Br := Gdip_BrushCreateSolid(0xffa0744a)
        if (BOSS != "") {
            if (Abs(gx - mobX) + Abs(gy - mobY) < 1)
                gx := Random(-9, 9), gy := Random(-11, 11)
            ex := gx - mobX, ey := gy - mobY, ed := Max(0.01, Sqrt(ex ** 2 + ey ** 2)), mobX += ex / ed * ms, mobY += ey / ed * ms
            if (dd < 5 && now > hitT)
                hits++, hitT := now + 900, hpMe := Max(0.05, hpMe - 0.25)
        } else if (dd > 0.8)
            mobX += ddx / dd * ms, mobY += ddy / dd * ms
        if (BOSS = "" && dd < 1.6 && now > hitT)
            hits++, hitT := now + 900, hpMe := Max(0.05, hpMe - 0.12)
        hpMe := Min(1, hpMe + dt * 0.02)
        if (z := Pt(mobX, mobY, &tx, &ty, 0.8))
            Gdip_FillEllipse(gfx, B["blk"], tx - F / z * 1.2, ty - F / z, F / z * 2.4, F / z * 1.8)
        if ((z := Pt(mobX, mobY, &tx, &ty, 2.2)) && z > 3) {
            bw := 140 * 12.6 / z, Gdip_FillRectangle(gfx, Bg, tx - bw / 2, ty, bw * 0.7, bw / 7), Gdip_FillRectangle(gfx, Bd, tx + bw * 0.2, ty, bw * 0.3, bw / 7)
            if (BOSS != "")
                Gdip_FillRectangle(gfx, Br, tx - bw / 2, ty - bw / 5, bw, bw / 7)
            Gdip_FillRectangle(gfx, WhiteB, tx - bw * 0.15, ty + 2, bw * 0.3, bw / 12)
        }
        if (hpMe < 0.99)
            Gdip_FillRectangle(gfx, B["blk"], W - 137, 13, 124, 15), Gdip_FillRectangle(gfx, Bh, W - 137, 13, 124 * hpMe, 15)
        try FileOpen("mob.txt", "w").Write("hits " hits " health " Round(hpMe, 2) " mob dist " Round(dd, 1))
    }
    if Giants.Has(field)
        for g9 in Giants[field]
            if ((z := Pt(g9[1], g9[2], &tx, &ty, 5)) && z > 1)
                u := F / z, Gdip_FillEllipse(gfx, B["red"], tx - u * 3.4, ty - u * 2.6, u * 6.8, u * 5.2)
    Pt(X, Y, &mx, &my, 0.7), Gdip_FillEllipse(gfx, B["me"], mx - 34, my - 40, 68, 80)
    if true {
        DllCall("SetPixel", "ptr", mdc, "int", 0, "int", 0, "uint", 0xABC000 + Dots.Length)
        for v in Dots
            DllCall("SetPixel", "ptr", mdc, "int", A_Index, "int", 0, "uint", Max(0, v))
    }
    BitBlt(hdc, 0, 0, W, H, mdc, 0, 0)
    try FileOpen("truth.txt", "w").Write(Round(X, 2) " " Round(Y, 2) " " got " " out " " Round(worst, 2) " " Round(pitch) " " lostT)
    global frames9 := (IsSet(frames9) ? frames9 : 0) + 1
    try FileOpen("extra.txt", "w").Write(Round(frames9 * 1000 / (A_TickCount - t0)) " fps " Round(Mod(Mod(yaw, 360) + 360, 360)) " " bumps)
}
