; Click-through overlay. Coordinates are relative to the same frame as LookAround.
global ChamLayer := 0

HideChams() {
    SetTimer ChamTween, 0
    if ChamLayer && ChamLayer.visible
        ChamLayer.win.Hide(), ChamLayer.visible := false
}

NewChamLayer(w, h) {
    win := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x8080020")
    ; Keep our marks out of the screen reader.
    if !DllCall("SetWindowDisplayAffinity", "ptr", win.Hwnd, "uint", 0x11)
        throw Error("Can't exclude chams from capture")
    dc := CreateCompatibleDC(), bitmap := CreateDIBSection(w, h, dc)
    old := SelectObject(dc, bitmap), gfx := Gdip_GraphicsFromHDC(dc), Gdip_SetSmoothingMode(gfx, 4)      ; smooth edges
    return {win:win, dc:dc, bitmap:bitmap, old:old, gfx:gfx, w:w, h:h, visible:false, tags:Map(), pens:Map()}
}

; Between scans, extrapolate only the display. Never advance TrackTime or movement.
ChamTween() {
    if (!ChamLayer || !ChamLayer.visible || !Running || S["Chams"] != "On" || !Here
        || !WinActive(S["Target"]) || ChamLayer.field != Here || ChamLayer.camera != Cam
        || ChamLayer.w != RealW || ChamLayer.h != RealH || A_TickCount-ChamLayer.scan > 160)
        return
    if (Dirs != "" || ChamLayer.moving || ChamLayer.missed)
        DrawChams([], true)
}

; Where you are in the picture that's on the screen right now.
ChamPosition(&cx, &cy) {
    t := NowMs() - ScreenLag, p := PosAt(t), cx := p.x, cy := p.y
    if (!Trail.Length || !TrackTime || Dirs = "" || t <= Trail[Trail.Length][1])
        return
    step := Min(160, t - Trail[Trail.Length][1]) / 1000 * LastSpeed * SpeedFix / 4
    if StrLen(Dirs) = 2
        step *= 0.70711
    cx += step * (!!InStr(Dirs,"d") - !!InStr(Dirs,"a"))
    cy += step * (!!InStr(Dirs,"w") - !!InStr(Dirs,"s"))
}

; The size and shape of a zone come from the map, so the only thing that can make the outline jump is a new reading of where we stand.
; We can't jump ourselves, so it follows our own steps exactly and takes in every correction little by little.
SteadySpot(cx, cy, &sx, &sy) {
    static field := 0, x := 0, y := 0, last := 0, off := 0
    now := NowMs(), dt := now - last, last := now
    if (field != Here || dt > 700)
        return (field := Here, sx := x := cx, sy := y := cy, off := 0)
    if (Dirs != "" && !Bump) {
        step := LastSpeed * SpeedFix / 4 * dt / 1000 * (StrLen(Dirs) = 2 ? 0.70711 : 1)
        x += step * (!!InStr(Dirs, "d") - !!InStr(Dirs, "a")), y += step * (!!InStr(Dirs, "w") - !!InStr(Dirs, "s"))
    }
    ex := cx - x, ey := cy - y, far := Sqrt(ex * ex + ey * ey)
    off := far > 2.5 ? off + dt : 0                 ; really somewhere else, like after a push? Then hurry, but only when it stays that way
    k := 1 - Exp(-dt / (off > 350 ? 60 : far > 2.5 ? 600 : 130))
    x += ex * k, y += ey * k, sx := x, sy := y
}

DrawChams(spots, tween := false) {
    global ChamLayer
    SetTimer ChamTween, 0
    if (RealW < 1 || RealH < 1)
        return
    try {
        layer := ChamLayer
        if layer && (layer.w != RealW || layer.h != RealH) {
            HideChams()
            for key, tag in layer.tags
                Gdip_DisposeImage(tag.img)
            for key, stroke in layer.pens
                Gdip_DeletePen(stroke)
            Gdip_DeleteGraphics(layer.gfx), SelectObject(layer.dc, layer.old)
            DeleteObject(layer.bitmap), DeleteDC(layer.dc), layer.win.Destroy()
            layer := ChamLayer := 0
        }
        if !layer
            layer := ChamLayer := NewChamLayer(RealW, RealH)
        if !tween {
            layer.scan := A_TickCount, layer.field := Here, layer.camera := Cam
            layer.tokens := Here ? Tracks.Clone() : []
            SetTimer HideChams, -450
        }
        layer.moving := Dirs != "", layer.missed := false
        ChamPosition(&cx, &cy)
        gfx := layer.gfx, wasUp := Lens.up, wasHop := Lens.HasProp("hop") ? Lens.hop : 0
        Lens.up += HopHeight(NowMs() - ScreenLag) - wasHop          ; a hop lifts the camera, so the marks have to follow it
        Gdip_GraphicsClear(gfx, 0)
        if Here {
            SteadySpot(cx, cy, &sx, &sy)
            left := -Here.wide - sx, right := Here.wide - sx, front := Here.long - sy, back := -Here.long - sy      ; exactly where the flowers end
            ; what lies behind the camera can't be drawn, that used to throw the outline all over the place. Stop at the bottom of the screen
            back0 := back, back := Max(back, (Lens.up / (Lens.s + 0.72 * Lens.c) - Lens.up * Lens.s) / Lens.c - Lens.back)
            if Here.HasProp("round") {          ; its corners are cut off
                corners := []               ; the Stump, tile by tile
                for p in [[8, 0], [4, 2], [2, 4], [0, 8]]
                    corners.InsertAt(1, ToScreen(left + p[1], Max(back, front - p[2])))
                for p in [[8, 0], [4, 2], [2, 4], [0, 8]]
                    corners.Push(ToScreen(right - p[1], Max(back, front - p[2])))
                for p in [[0, 8], [2, 4], [4, 2], [8, 0]]
                    corners.Push(ToScreen(right - p[1], Max(back, back0 + p[2])))
                for p in [[8, 0], [4, 2], [2, 4], [0, 8]]
                    corners.Push(ToScreen(left + p[1], Max(back, back0 + p[2])))
            } else
                corners := [ToScreen(left,front),ToScreen(right,front),ToScreen(right,back),ToScreen(left,back)]
            if (S["ChamZone"] != "Off")
                ChamField(gfx, corners, Stat.field)
            for foe in Foes {
                if (S["ChamMobs"] = "Off")
                    break
                if (foe.ghost || !foe.HasProp("bar") || !foe.bar || (!foe.boss && foe.seen < 2))
                    continue
                b := foe.bar
                ChamMob(gfx, (b[1]+b[3])/2, b[2], b[3]-b[1], foe.boss ? "BOSS" : "MOB", Sqrt((foe.x-cx)**2 + (foe.y-cy)**2))
            }
        }
        if (S["ChamTokens"] = "Off") {
        } else if layer.tokens.Length {
            ; Invert ToField(x,y,0.7) so the box stays at token height.
            up := Lens.up - 0.7
            for t in layer.tokens {
                if (!RealToken(t) || A_TickCount - t.last > 240 + Sight.lag * 2.5)
                    continue
                if !t.here
                    layer.missed := true
                d := Lens.back + t.y - cy, z := d*Lens.c + up*Lens.s
                if z <= 1
                    continue
                zoom := Lens.f/z
                x := windowWidth/2 + zoom*(t.x-cx)
                y := windowHeight/2 + zoom*(up*Lens.c-d*Lens.s)
                total := TokenTime(t.kind), left1 := total - (A_TickCount - t.first) / 1000
                if (t = Target && t.here)
                    ChamPath(gfx, ToScreen(0, 0), [x, y], KindColor(t.kind))
                ChamToken(gfx, x, y, Max(11, Max(t.wide, t.tall) * zoom + 5), t.kind, left1, total, t = Target, t.here, t.fresh)
            }
        } else if !Sight.on {
            for spot in spots
                ChamToken(gfx, spot.px, spot.py, spot.radius, spot.kind, 0, 0, false, true)
        }
        if !UpdateLayeredWindow(layer.win.Hwnd, layer.dc, windowX, windowY, RealW, RealH)
            throw Error("Can't draw chams")
        if !layer.visible
            DllCall("ShowWindow", "ptr", layer.win.Hwnd, "int", 8), layer.visible := true
        if Here && Running
            SetTimer ChamTween, -15
        Lens.up := wasUp
    } catch as err {
        if IsSet(wasUp)
            Lens.up := wasUp
        HideChams()
        S["Chams"] := "Off"
        Log("Chams off: " err.Message " line " err.Line)
    }
}

ChamPen(argb, wide := 2) {
    pens := ChamLayer.pens, key := argb "|" wide
    if !pens.Has(key) {
        pens[key] := Gdip_CreatePen(argb, wide)
        DllCall("gdiplus\GdipSetPenLineCap197819", "ptr", pens[key], "int", 2, "int", 2, "int", 0)      ; round ends
        DllCall("gdiplus\GdipSetPenLineJoin", "ptr", pens[key], "int", 2)
    }
    return pens[key]
}
; Every kind has its own color, so you know what it is without reading.
KindColor(kind) {
    static colors := Map("Honey", 0xFFC93C, "Treat", 0xFF9F45, "Haste", 0xFFF275, "Focus", 0x6BFF8E, "Bomb", 0xB9C6FF, "Red Boost", 0xFF6B6B
        , "Blue Boost", 0x5BA8FF, "Token Link", 0xC58BFF, "Baby Love", 0xFF8FD8, "Tabby", 0xFFB057, "Inspire", 0xFFE08A, "Melody", 0xFF9CF0
        , "Precise", 0xFF4FA3, "Bear Morph", 0xD9A066, "Target", 0xFF5252, "Coconut", 0xE8D8C3, "Bubble", 0x6FE3FF, "Flame", 0xFF7A33)
    return colors.Has(kind) ? colors[kind] : 0x52F2FF
}
; Soft light around a line: wide and faint first, then thin and bright.
ChamGlow(gfx, x1, y1, x2, y2, rgb, wide := 2) {
    for s in [[wide + 8, 0x1C], [wide + 4, 0x3C], [wide, 0xF0]]
        Gdip_DrawLine(gfx, ChamPen(s[2] << 24 | rgb, s[1]), x1, y1, x2, y2)
}
; The zone: faint edges and four bright corners lying on the ground.
ChamField(gfx, corners, name) {
    pts := []
    for c in corners
        pts.Push([c[1] * UiSize, c[2] * UiSize])
    loop pts.Length {
        a := pts[A_Index], b := pts[Mod(A_Index, pts.Length) + 1], long1 := Sqrt((b[1]-a[1])**2 + (b[2]-a[2])**2)
        if (long1 < 4)
            continue
        Gdip_DrawLine(gfx, ChamPen(0x2467FF91, 7), a[1], a[2], b[1], b[2])
        Gdip_DrawLine(gfx, ChamPen(0x7867FF91, 2), a[1], a[2], b[1], b[2])
        part := Min(0.22, 90 / long1)
        for e in [[a, b], [b, a]]
            ChamGlow(gfx, e[1][1], e[1][2], e[1][1] + (e[2][1]-e[1][1]) * part, e[1][2] + (e[2][2]-e[1][2]) * part, 0x8CFFB0, 4)
    }
    ChamPill(gfx, (pts[1][1] + pts[2][1]) / 2, Max(offsetY * UiSize + 62, pts[1][2] - 34), name, 0x8CFFB0, 15)
}
; A dotted trail to the token it's going for.
ChamPath(gfx, from, to, rgb) {
    x1 := from[1] * UiSize, y1 := from[2] * UiSize, x2 := to[1] * UiSize, y2 := to[2] * UiSize
    far := Sqrt((x2-x1)**2 + (y2-y1)**2), n := Min(24, Floor(far / 16)), shift := Mod(A_TickCount // 12, 100) / 100
    loop Max(0, n - 1) {
        k := (A_Index - 1 + shift) / n, size := 2.5 + 2 * k
        Gdip_FillEllipse(gfx, Brush(0xFFFFFF, 80 + 16 * Round(10 * k)), x1 + (x2-x1)*k - size, y1 + (y2-y1)*k - size, size*2, size*2)
    }
}
; A ring that empties while the token's time runs out, with its name and the seconds above it.
ChamToken(gfx, x, y, r, kind, left1, total, aimed, here, sure := true) {     ; not sure: it lay there already when we first saw it, so this is the most it can be
    x *= UiSize, y *= UiSize, r *= UiSize, rgb := KindColor(kind), a := here ? 1 : 0.45
    share := total ? Max(0, Min(1, left1 / total)) : 1
    time := share > 0.5 ? 0x5CFF87 : share > 0.25 ? 0xFFD23F : 0xFF4D4D
    if aimed {
        beat := r + 8 + 2.5 * Sin(A_TickCount / 130)
        loop 4                          ; a turning crosshair around the one it's going for
            Gdip_DrawArc(gfx, ChamPen(0xF0FFFFFF, 3), x - beat, y - beat, 2 * beat, 2 * beat, A_Index * 90 + Mod(A_TickCount / 8, 360), 38)
    }
    Gdip_DrawEllipse(gfx, ChamPen(Round(0x38 * a) << 24 | rgb, 14), x-r, y-r, 2*r, 2*r)
    Gdip_DrawEllipse(gfx, ChamPen(Round(0xD8 * a) << 24 | 0x0B1622, 7), x-r, y-r, 2*r, 2*r)
    if (total && left1 > 0)
        Gdip_DrawArc(gfx, ChamPen(Round(0xFF * a) << 24 | time, 4), x-r, y-r, 2*r, 2*r, -90, 360 * share)
    else
        Gdip_DrawEllipse(gfx, ChamPen(Round(0xF0 * a) << 24 | rgb, 3), x-r, y-r, 2*r, 2*r)
    if here
        ChamPill(gfx, x, y - r - 31, kind, rgb, 14, total && left1 > 0.05 ? (sure ? "" : Chr(0x2264)) Format("{:.1f}", left1) : "", time)
}
; Red corners around a mob, with how far away it is.
ChamMob(gfx, x, y, wide, name, far) {
    x *= UiSize, y *= UiSize, w := wide * UiSize / 2 + 12, h := w * 1.5, rgb := name = "BOSS" ? 0xFF9A3D : 0xFF5C5C, arm := w * 0.35
    for c in [[-1, 0], [1, 0], [-1, 1], [1, 1]] {
        px := x + c[1] * w, py := y - 12 + c[2] * h
        ChamGlow(gfx, px, py, px - c[1] * arm, py, rgb, 3), ChamGlow(gfx, px, py, px, py + (c[2] ? -arm : arm), rgb, 3)
    }
    ChamPill(gfx, x, y - 40, name "  " Round(far) "m", rgb, 13)
}
; Dark rounded label. Each distinct one is only drawn once.
ChamPill(gfx, x, y, label, rgb, size, extra := "", tint := 0) {      ; extra: a second part in its own color, like the seconds
    tags := ChamLayer.tags, key := rgb "|" size "|" label "|" extra "|" tint
    if !tags.Has(key) {
        if (tags.Count > 600) {         ; seconds in three colors add up
            for k, old in tags
                Gdip_DisposeImage(old.img)
            tags.Clear()
        }
        w1 := Ceil(StrLen(label) * size * 0.56 + size * 1.1), w2 := extra = "" ? 0 : Ceil(StrLen(extra) * size * 0.6 + size * 0.7), w := w1 + w2, h := Round(size * 1.6)
        img := Gdip_CreateBitmap(w, h, 0xE200B), canvas := Gdip_GraphicsFromImage(img), Gdip_SetSmoothingMode(canvas, 4)
        RoundBox(canvas, rgb, 0, 0, w, h, h / 2, 150), RoundBox(canvas, 0x0B1622, 1.2, 1.2, w - 2.4, h - 2.4, h / 2 - 1.2, 235)
        Write_(canvas, label, 0, 0, w1, h, size, rgb)
        if w2
            RoundBox(canvas, tint, w1 - 2, 2.5, w2, h - 5, (h - 5) / 2, 255), Write_(canvas, extra, w1 - 2, 0, w2, h, size, 0x0B1622)
        Gdip_DeleteGraphics(canvas), tags[key] := {img: img, w: w, h: h}
    }
    t := tags[key]
    Gdip_DrawImage(gfx, t.img, Max(0, Min(RealW - t.w, Round(x - t.w / 2))), Max(0, Round(y)), t.w, t.h, 0, 0, t.w, t.h)
}
