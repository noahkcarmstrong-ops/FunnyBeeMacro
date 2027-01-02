; Haste-aware walking from Natro Macro by SP (GPL-3.0), changed for Funny Bee Macro.
; Distances are in flower tiles (4 studs).
Walk(n)
{
	Track(0)
	walked := 0
	while (walked < n)
	{
		Guard()    ; stops at once if you press Stop, waits if you leave Roblox
		HopTick()  ; mobs
		TurnTick() ; the camera can turn while we run
		if (FieldLocked && LastSpeed && A_TickCount - MoveReadAt < 32) {
			; Use the latest frame between reads, without capturing identical icons in a tight loop.
			DllCall("Sleep", "uint", 2)
			walked += Track(0)
		} else {
			speed := DetectMovespeed(&s, &f)
			if (speed = 10000000)
				throw StopRun("Lost the game window")
			walked += Track(speed)
		}
	}
}
; Adds the ground covered since the last call to your position, in the direction being held.
; Everything that takes time between steps gets counted too, so nothing drifts.
; Timers and keys can cut in at any moment, and both of these work on Trail. So one at a time.
Track(speed)
{
	was := Critical("On")
	try return TrackNow(speed)
	finally Critical(was)
}
TrackNow(speed)
{
	global PosX, PosY, TrackTime, LastSpeed, OdoX, OdoY
	static freq := 0, init := DllCall("QueryPerformanceFrequency", "Int64*", &freq)
	DllCall("QueryPerformanceCounter", "Int64*", &now := 0)
	if speed
		LastSpeed := speed
	gone := TrackTime ? (now - TrackTime) / freq * LastSpeed / 4 * (Here ? SpeedFix : SpeedFixes[OnBear]) : 0
	TrackTime := now
	if (Dirs = "") {
		Trail.Push([now * 1000 / freq, OdoX, OdoY])
		if (Trail.Length > 60)
			Trail.RemoveAt(1, 20)
		return 0
	}
	side := (InStr(Dirs, "d") ? 1 : 0) - (InStr(Dirs, "a") ? 1 : 0)
	ahead := (InStr(Dirs, "w") ? 1 : 0) - (InStr(Dirs, "s") ? 1 : 0)
	part := side && ahead ? 0.70711 : 1
	PosX += side * gone * part, PosY += ahead * gone * part
	OdoX += side * gone * part, OdoY += ahead * gone * part
	if !Here
		WorldStep(side * gone * part, ahead * gone * part)
	Trail.Push([now * 1000 / freq, OdoX, OdoY])
	if (Trail.Length > 60)
		Trail.RemoveAt(1, 20)
	return gone
}
; A picture always shows where you were a moment ago: the game draws it, then we grab it. ScreenLag is that delay in ms.
; It's learned from tokens: when you turn, everything seems to jump by exactly the delay times the change in speed.
global Trail := [], ScreenLag := 45, LagUp := 0, LagDown := 0
NowMs() {
	static freq := 0, init := DllCall("QueryPerformanceFrequency", "Int64*", &freq)
	DllCall("QueryPerformanceCounter", "Int64*", &now := 0)
	return now * 1000 / freq
}
; Where you were at that moment, and how fast you went, in tiles and tiles a second.
PosAt(t)
{
	was := Critical("On")
	try return PosThen(t)
	finally Critical(was)
}
PosThen(t)
{
	i := Trail.Length
	if !i
		return {x: PosX, y: PosY, vx: 0, vy: 0}
	while (i > 1 && Trail[i][1] > t)
		i--
	a := Trail[i], b := i < Trail.Length ? Trail[i + 1] : a, span := b[1] - a[1], part := span > 0 ? Max(0, Min(1, (t - a[1]) / span)) : 0
	ox := a[2] + (b[2] - a[2]) * part, oy := a[3] + (b[3] - a[3]) * part
	return {x: PosX - OdoX + ox, y: PosY - OdoY + oy, vx: span > 0 ? (b[2] - a[2]) / span * 1000 : 0, vy: span > 0 ? (b[3] - a[3]) / span * 1000 : 0}
}
LearnLag(ex, ey, dvx, dvy)
{
	global LagUp, LagDown, ScreenLag
	if (Abs(dvx) + Abs(dvy) < 3 || Abs(ex) + Abs(ey) > 1.6)
		return
	LagUp += ex * dvx + ey * dvy, LagDown += dvx * dvx + dvy * dvy
	if (LagDown < 2500)
		return
	ScreenLag := Max(0, Min(160, ScreenLag + LagUp / LagDown * 1000 * 0.4)), LagUp := LagDown := 0
}

global MoveReadAt := 0
DetectMovespeed(&s, &f, hasteCap:=0)
{
	DllCall("QueryPerformanceCounter", "Int64*", &s := 0)

	global windowX, windowY, windowWidth, windowHeight, hasty_guard, gifted_hasty, base_movespeed, buff_characters, bitmaps, offsetY

	; check roblox window exists
	UpdateWindow()
	if (windowWidth = 0)
		return (DllCall("QueryPerformanceCounter", "Int64*", &f := 0), 10000000) ; large number to break walk loop

	; get screen bitmap of buff area from client window
	pBMArea := Grab(windowX "|" windowY+offsetY+48 "|" windowWidth "|38")

	try v := ReadMoveIcons(pBMArea, hasteCap)
	finally Gdip_DisposeImage(pBMArea)
	DllCall("QueryPerformanceCounter", "Int64*", &f := 0)
	static looks := 0, spent := 0
	if (looks < 500 && ++looks) {
		spent += f - s
		if (looks = 500)
			DllCall("QueryPerformanceFrequency", "Int64*", &hz := 1), Log("Reading your boosts takes " Round(spent / looks / hz * 1000, 1) " ms")
	}
	return v
}

; Speed bonuses: github.com/NatroTeam/NatroMacro/blob/main/lib/Walk.ahk
; Gummy Bear Morph has a separate +24 bonus (www.bsswiki.org/wiki/Buffs).
ReadMoveIcons(pBMArea, hasteCap := 0)
{
	global MoveReadAt
	if !hasteCap
		MoveReadAt := A_TickCount
	; Pre-filter all visible slots, not just the first 14. Only candidates need
	; the full icon checks. Don't call any GDI+ functions while locked.
	slots := Gdip_GetImageWidth(pBMArea) // 38
	candidates := [], bear := 0, haste := 0, coconut_haste := 0
	if Gdip_LockBits(pBMArea, 0, 0, slots*38, 38, &stride, &scan, &data, 1)
		return base_movespeed * (hasty_guard ? 1.1 : 1) * (gifted_hasty ? 1.15 : 1)
	try {
		loop slots {
			x := (A_Index - 1) * 38, col := scan + 4*x
			; Every accepted Haste icon has a pale corner at y=34, 35 or 37.
			if ((NumGet(col, 34*stride + 8, "UInt") & 255) >= 225 || (NumGet(col, 35*stride + 8, "UInt") & 255) >= 225 || (NumGet(col, 37*stride + 8, "UInt") & 255) >= 225)
				candidates.Push(x)
			if (!bear && BearFace(col, stride))
				bear := 4
			; Panda and Polar share the eye/nose layout. Their icon background
			; changes as time runs down, so check the face itself too.
			if ((NumGet(col, 34*stride + 76, "UInt") & 255) < 100
				&& (NumGet(col, 17*stride + 56, "UInt") & 255) < 115
				&& (NumGet(col, 17*stride + 96, "UInt") & 255) < 115
				&& Min(Rgb(NumGet(col, 21*stride + 76, "UInt") & 0xFFFFFF)*) > 170
				&& Min(Rgb(NumGet(col, 30*stride + 12, "UInt") & 0xFFFFFF)*) > 165
				&& Min(Rgb(NumGet(col, 30*stride + 140, "UInt") & 0xFFFFFF)*) > 165)
				bear := 4
			muzzle := NumGet(col, 28*stride + 68, "UInt")
			red := (muzzle >> 16) & 255
			if (red <= 165 || red - (muzzle & 255) <= 40 || red <= ((muzzle >> 8) & 255))
				continue
			eyes := NumGet(col, 18*stride + 56, "UInt") | NumGet(col, 18*stride + 96, "UInt")
			if (eyes & 0x808080)
				continue
			c2 := Rgb(NumGet(col, 18*stride + 56, "UInt") & 0xFFFFFF)
			c3 := Rgb(NumGet(col, 18*stride + 96, "UInt") & 0xFFFFFF)
			c4 := Rgb(NumGet(col, 22*stride + 16, "UInt") & 0xFFFFFF)
			if (Max(c2*) < 75 && Max(c3*) < 75 && Max(c4*) < 130 && Max(c4*) > 70 && Max(c4*) - Min(c4*) < 25)
				bear := 4
		}
	} finally Gdip_UnlockBits(pBMArea, &data)
	for x in candidates {
		if !IsHaste(pBMArea, x) && !RunnerIcon(pBMArea, x)
			continue
		if haste {
			coconut_haste := 1
			break
		}
		haste := StackNumber(pBMArea, x)
	}
	blur := UiSize = 1 ? 0 : 16		; resized icons are a little soft
	; find other movespeed affecting buffs (haste+, bear, oil, super smoothie)
	haste_plus := (Gdip_ImageSearch(pBMArea, bitmaps["pBMHastePlus"], , , 25, , 27, blur, , 2) = 1) ; SearchDirection 2 is faster for on/off
	oil := (Gdip_ImageSearch(pBMArea, bitmaps["pBMOil"], , , 25, , 27, 4 + blur, , 2) = 1)
	smoothie := (Gdip_ImageSearch(pBMArea, bitmaps["pBMSmoothie"], , , 25, , 27, 4 + blur, , 2) = 1)
	for v in ["Gummy","Brown","Black","Panda","Polar","Science","Mother"]
	{
		if (Gdip_ImageSearch(pBMArea, bitmaps["pBMBear" v], , , 25, , 27, 8 + blur, , 2) = 1)
		{
			bear := v = "Gummy" ? 24 : 4
			break
		}
	}
	bear := BearForm(bear)
	; use movespeed formula on obtained values
	v := ((base_movespeed + (coconut_haste ? 10 : 0) + bear) * (hasty_guard ? 1.1 : 1) * (gifted_hasty ? 1.15 : 1) * (1 + max(0, haste-hasteCap)*0.1) * (haste_plus ? 2 : 1) * (oil ? 1.2 : 1) * (smoothie ? 1.25 : 1))

	if (haste || coconut_haste || bear || haste_plus || oil || smoothie)
		global BoostSeen := A_TickCount
	if !hasteCap
		LiveSpeed(v, (haste ? " + Haste x" haste : "") (coconut_haste ? " + Coconut" : "") (bear ? bear = 24 ? " + Gummy" : " + Bear" : "") (haste_plus ? " + Haste+" : "") (oil ? " + Oil" : "") (smoothie ? " + Smoothie" : ""))
	return v
}

; Any bear: two dark eyes, something lighter between them, a light snout with a dark nose, the same left and right. Works for every color and
; however much of the icon has gone dark already. Missing it means walking 15% too far (January 1: past the cannon, bag lost)
BearFace(col, stride) {
	light := (x, y1, y2, w := 1) => BearLight(col, stride, x, y1, y2, w)
	left := light(13, 15, 17, 2), mid := light(19, 15, 17, 3)
	if (left >= mid * 0.72 || mid - left <= 20)
		return false
	right := light(24, 15, 17, 2), eye := Max(left, right)
	if (eye >= mid * 0.72 || mid - eye <= 20 || Abs(left - right) >= 32)
		return false
	snout := light(19, 26, 28, 3), nose := light(19, 33, 35, 3)
	if (nose >= snout * 0.62 || snout <= mid * 0.78)
		return false
	side1 := light(13, 33, 35, 3), side2 := light(25, 33, 35, 3)
	return Abs(side1 - side2) < 30 && Min(side1, side2) > nose + 15 && Min(light(9, 15, 17, 3), light(28, 15, 17, 3)) > eye - 25
		&& Abs(light(19, 8, 10, 3) - mid) < 60 && Abs(light(8, 27, 29, 3) - light(30, 27, 29, 3)) < 30
}
BearLight(col, stride, x, y1, y2, w) {
	sum := 0, x -= (w - 1) // 2
	loop y2 - y1 + 1 {
		line := col + (y1 + A_Index - 1) * stride + x * 4
		loop w
			c := NumGet(line + (A_Index - 1) * 4, "UInt"), sum += ((c >> 16 & 255) * 299 + (c >> 8 & 255) * 587 + (c & 255) * 114) / 1000
	}
	return sum / (w * (y2 - y1 + 1))
}

; Compressed screenshots and scaling soften the border. Check the runner's
; extended foot between the pale lower corners; a Melody note has a black head.
RunnerIcon(bmp, x) {
	body := Rgb(Gdip_GetPixel(bmp,x+22,19) & 0xFFFFFF)
	if (Min(body*) < 102 || Max(body*) > 150 || Max(body*) - Min(body*) > 24)
		return false
	for y in [36,35,34] {
		if (Diff(Gdip_GetPixel(bmp,x+4,y) & 0xFFFFFF, 0xF0F0F0) > 28
			|| Diff(Gdip_GetPixel(bmp,x+11,y) & 0xFFFFFF, 0xF0F0F0) > 28
			|| Diff(Gdip_GetPixel(bmp,x+35,y) & 0xFFFFFF, 0xF0F0F0) > 28)
			continue
		for dx in [6,8,9] {
			foot := Rgb(Gdip_GetPixel(bmp,x+dx,y-9) & 0xFFFFFF)
			if (Min(foot*) < 66 || Max(foot*) > 165 || Max(foot*) - Min(foot*) > 38)
				continue 2
		}
		return true
	}
	return false
}
