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
    old := SelectObject(dc, bitmap), gfx := Gdip_GraphicsFromHDC(dc)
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

ChamPosition(&cx, &cy) {
    static freq := 0, init := DllCall("QueryPerformanceFrequency", "Int64*", &freq)
    cx := PosX, cy := PosY
    if (!TrackTime || Dirs = "")
        return
    DllCall("QueryPerformanceCounter", "Int64*", &now := 0)
    step := Min(0.16, Max(0, (now-TrackTime)/freq)) * LastSpeed * SpeedFix / 4
    if StrLen(Dirs) = 2
        step *= 0.70711
    cx += step * (!!InStr(Dirs,"d") - !!InStr(Dirs,"a"))
    cy += step * (!!InStr(Dirs,"w") - !!InStr(Dirs,"s"))
}

DrawChams(spots, tween := false) {
    global ChamLayer
    static checks := Map("w",[0,3.4],"wd",[1.82,1.82],"d",[2.6,0],"sd",[1.82,-1.82],"s",[0,-2.6],"sa",[-1.82,-1.82],"a",[-2.6,0],"wa",[-1.82,1.82])
    SetTimer ChamTween, 0
    if (RealW < 1 || RealH < 1)
        return
    try {
        layer := ChamLayer
        if layer && (layer.w != RealW || layer.h != RealH) {
            HideChams()
            for key, img in layer.tags
                Gdip_DisposeImage(img)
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
        gfx := layer.gfx
        Gdip_GraphicsClear(gfx, 0)
        if Here {
            left := -Here.wide - cx, right := Here.wide - cx
            front := Here.long - cy, back := -Here.long - cy
            corners := [ToScreen(left,front),ToScreen(right,front),ToScreen(right,back),ToScreen(left,back)]
            pen := ChamPen(0xCC67FF91)
            prev := corners[4]
            for pt in corners {
                Gdip_DrawLine(gfx, pen, prev[1]*UiSize, prev[2]*UiSize, pt[1]*UiSize, pt[2]*UiSize)
                prev := pt
            }
            ChamTag(gfx, RealW/2, Max(8, corners[1][2]*UiSize), Stat.field " (est.)", 0x67FF91)
            for foe in Foes {
                if (foe.ghost || !foe.HasProp("bar") || !foe.bar || (!foe.boss && foe.seen < 2))
                    continue
                b := foe.bar
                ChamBox(gfx, (b[1]+b[3])/2, b[2], (b[3]-b[1])/2+4, 9, foe.boss ? "Boss" : "Mob", 0xFF6464)
            }
        }
        for key, delta in checks {
            if EdgeAhead(key) {
                pt := ToScreen(delta*)
                ChamBox(gfx, pt[1], pt[2], key = "w" ? Abs(ToScreen(1.6,3.4)[1]-pt[1])+28 : 28, 28, "Edge", 0xFFAD38)
            }
        }
        if layer.tokens.Length {
            ; Invert ToField(x,y,0.7) so the box stays at token height.
            up := Lens.up - 0.7
            for t in layer.tokens {
                if (!t.here && t.hits < 2) || A_TickCount - t.last > 240
                    continue
                if !t.here
                    layer.missed := true
                d := Lens.back + t.y - cy, z := d*Lens.c + up*Lens.s
                if z <= 1
                    continue
                zoom := Lens.f/z
                x := windowWidth/2 + zoom*(t.x-cx)
                y := windowHeight/2 + zoom*(up*Lens.c-d*Lens.s)
                r := Max(10, Round(0.36*zoom/4)*4+3)
                ChamBox(gfx, x,y,r,r,t.kind, t.here ? 0x52F2FF : 0x75B1C0)
            }
        } else {
            for spot in spots
                ChamBox(gfx, spot.px, spot.py, spot.radius, spot.radius, spot.kind, 0x52F2FF)
        }
        if !UpdateLayeredWindow(layer.win.Hwnd, layer.dc, windowX, windowY, RealW, RealH)
            throw Error("Can't draw chams")
        if !layer.visible
            DllCall("ShowWindow", "ptr", layer.win.Hwnd, "int", 8), layer.visible := true
        if Here && Running
            SetTimer ChamTween, -15
    } catch as err {
        HideChams()
        S["Chams"] := "Off"
        Log("Chams off: " err.Message " line " err.Line)
    }
}

ChamPen(argb) {
    pens := ChamLayer.pens
    if !pens.Has(argb)
        pens[argb] := Gdip_CreatePen(argb, 2)
    return pens[argb]
}

ChamBox(gfx, x, y, rx, ry, label, color) {
    x *= UiSize, y *= UiSize, rx *= UiSize, ry *= UiSize
    pen := ChamPen(0xFF000000 | color)
    Gdip_DrawRectangle(gfx, pen, x-rx, y-ry, 2*rx, 2*ry)
    ChamTag(gfx, x, y-ry-19, label, color)
}

ChamTag(gfx, x, y, label, color) {
    w := StrLen(label)*8+14, x := Max(0, Min(RealW-w, Round(x-w/2))), y := Max(0, Round(y))
    ; Only the positions change. Draw each distinct label once, in premultiplied ARGB.
    tags := ChamLayer.tags, key := color "|" label
    if !tags.Has(key) {
        tags[key] := Gdip_CreateBitmap(w, 19, 0xE200B)
        canvas := Gdip_GraphicsFromImage(tags[key])
        RoundBox(canvas, 0x081522, 0, 0, w, 19, 4, 230)
        Write_(canvas, label, 0, 0, w, 19, 13, color)
        Gdip_DeleteGraphics(canvas)
    }
    Gdip_DrawImage(gfx, tags[key], x, y, w, 19, 0, 0, w, 19)
}
