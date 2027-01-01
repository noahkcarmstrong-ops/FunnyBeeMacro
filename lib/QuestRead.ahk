; Reads the quest list box by box. Every quest is a light bar with its name, and under it a bar for every task that fills up green.
; The boxes say exactly what belongs together and the green says exactly how far it is, so a misread number can't ruin it.
QuestKind(c) {
    r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
    return g > 140 && g > r + 35 && g > b + 45 ? "g" : r > 95 && r > g * 1.45 && r > b * 1.7 ? "r" : Min(r, g, b) > 95 && Max(r, g, b) - Min(r, g, b) < 75 ? "t" : "."
}
; bmp: the game window. Returns [{title, tasks: [{text, pct, ...}], complete, y}]
ReadBoxes(bmp, words := true) {
    Gdip_LockBits(bmp, 0, 0, Min(windowWidth, 420), windowHeight, &stride, &scan0, &data)
    Px := (x, y) => QuestKind(NumGet(scan0 + y * stride + x * 4, "uint"))
    runs := [], cur := "", from := 0, top := offsetY + 150, low := Min(windowHeight - 60, offsetY + 860)
    loop low - top {
        y := top + A_Index - 1, right := left := 0
        for x in [249, 251, 253]
            right += Px(x, y) = "t"
        for x in [8, 10, 11]
            left += (k := Px(x, y)) = "g" || k = "r"
        k := right >= 2 ? "t" : left >= 2 ? "b" : "."
        if (k != cur) {
            if (cur ~= "^[tb]$" && y - from >= 12)
                runs.Push({k: cur, a: from, b: y - 1})
            cur := k, from := y
        }
    }
    for r in runs
        if (r.k = "b") {
            most := 0
            for y in [r.a + 2, r.b - 2] {
                far := 5
                loop 250
                    if (Px(5 + A_Index, y) = "g")
                        far := 5 + A_Index
                most := Max(most, (far - 5) / 2.5)
            }
            r.pct := most >= 99.4 ? 100 : most > 0 ? Min(99.9, most + 0.4) : 0
        }
    Gdip_UnlockBits(bmp, &data)
    out := []
    for i, r in runs {
        if (r.k = "b" && out.Length && r.a - last <= 8) {
            last := r.b, q := out[out.Length]
            if words
                q.tasks.Push(ReadBar(bmp, r))
            else
                q.tasks.Push({text: "", pct: r.pct})
        } else if (r.k = "t" && i < runs.Length && runs[i + 1].k = "b" && runs[i + 1].a - r.b <= 8)
            last := r.b, out.Push({title: words ? ReadName(bmp, r.b) : "", y: (r.b - 10), tasks: [], complete: false, face: 0})
    }
    for q in out {                      ; "Complete! Talk to Black Bear" is a bar too, a full one
        for t in q.tasks
            if (t.HasProp("raw") && Near(t.raw, "Complete! Talk to") <= 4)
                q.complete := true, q.talk := t.raw
        if q.complete
            q.tasks := []
    }
    return out
}
CutText(bmp, x, y, w, h, mode) {
    big := Gdip_CreateBitmap(w * 3 + 40, h * 3 + 40), gfx := Gdip_GraphicsFromImage(big)
    Gdip_SetInterpolationMode(gfx, 7), Gdip_GraphicsClear(gfx, 0xFFA04836)
    Gdip_DrawImage(gfx, bmp, 20, 20, w * 3, h * 3, x, y, w, h), Gdip_DeleteGraphics(gfx), text := ""
    try for line in OcrLines(big, mode)
        text .= (text = "" ? "" : " ") line.text
    Gdip_DisposeImage(big)
    return Trim(text)
}
ReadName(bmp, bottom) {
    best := ""
    for mode in [0, 85, 120] {
        text := RegExReplace(CutText(bmp, 27, bottom - 20, 208, 22, mode), "\s+[xX×*:]\s*$")
        if (StrLen(RegExReplace(text, "[^A-Za-z]")) > StrLen(RegExReplace(best, "[^A-Za-z]")))
            best := text
    }
    return best
}
; Reads a task a few times and keeps the one whose numbers fit the green bar
ReadBar(bmp, r) {
    best := 0, off := 999
    for mode in [85, 100, 0, 120] {
        t := {text: CutText(bmp, 6, r.a - 1, 250, r.b - r.a + 3, mode)}
        if (StrLen(t.text) < 5)
            continue
        ReadTask(t), miss := Abs(t.pct - r.pct) + (t.kind = "" ? 25 : 0) + (t.need ? 0 : 20)
        if (miss < off)
            best := t, off := miss
        if (off < 1.5)
            break
    }
    if !best
        best := {text: "?", kind: "", have: 0, need: 0, pct: 0, fields: []}
    best.raw := best.text
    if (Abs(best.pct - r.pct) > 1.5 && best.need > 0)     ; the number was misread, the bar never is
        best.have := Round(best.need * r.pct / 100)
    best.pct := r.pct
    return best
}
; The little face in front of a quest's name. Kept on this PC only, as the icon for whoever it is
FaceOf(bmp, bottom) => Gdip_CloneBitmapArea(bmp, 8, bottom - 18, 17, 17)
FaceColors(face) {
    out := []
    loop 64
        c := Gdip_GetPixel(face, 1 + Mod(A_Index - 1, 8) * 2, 1 + (A_Index - 1) // 8 * 2), out.Push(c >> 16 & 255, c >> 8 & 255, c & 255)
    return out
}
SameFace(a, b) {
    off := 0
    for i, v in a
        off += Abs(v - b[i])
    return off / a.Length
}
; ---- pictures. A file in the pictures folder always wins: "Black Bear.png", "Clover.png"... Else the face from your own quest list
Picture(name) {
    static cache := Map(), at := Map()
    if (cache.Has(name) && (cache[name] || A_TickCount - at[name] < 5000))
        return cache[name]
    at[name] := A_TickCount, cache[name] := 0
    for path in ["pictures\" name ".png", "pictures\" name ".jpg", "pictures\from your game\" name ".png"]
        if FileExist(path) && (bmp := Gdip_CreateBitmapFromFile(path)) > 0
            return cache[name] := bmp
    return 0
}
DrawPicture(gfx, bmp, x, y, w, h, a) {          ; fitted inside the box, never stretched
    Gdip_GetImageDimensions(bmp, &iw, &ih), k := Min(w / iw, h / ih)
    Gdip_SetInterpolationMode(gfx, 7), Gdip_DrawImage(gfx, bmp, x + (w - iw * k) / 2, y + (h - ih * k) / 2, iw * k, ih * k, 0, 0, iw, ih, a / 255)
}
