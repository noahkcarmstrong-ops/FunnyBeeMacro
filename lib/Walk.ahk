; Haste-aware walking from Natro Macro by SP (GPL-3.0), changed for Funny Bee Macro.
; Distances are in flower tiles (4 studs).
Walk(n)
{
	Track(0)
	walked := 0
	while (walked < n)
	{
		Guard()    ; stops at once if you press Stop, waits if you leave Roblox
		TurnTick() ; the camera can turn while we run
		walked += Track(DetectMovespeed(&s, &f))
	}
}
; Adds the ground covered since the last call to your position, in the direction being held.
; Everything that takes time between steps gets counted too, so nothing drifts.
Track(speed)
{
	global PosX, PosY, TrackTime, LastSpeed, OdoX, OdoY
	static freq := 0, init := DllCall("QueryPerformanceFrequency", "Int64*", &freq)
	DllCall("QueryPerformanceCounter", "Int64*", &now := 0)
	if speed
		LastSpeed := speed
	gone := TrackTime ? (now - TrackTime) / freq * LastSpeed / 4 * (Here ? SpeedFix : SpeedFixes[OnBear]) : 0
	TrackTime := now
	if (Dirs = "")
		return 0
	side := (InStr(Dirs, "d") ? 1 : 0) - (InStr(Dirs, "a") ? 1 : 0)
	ahead := (InStr(Dirs, "w") ? 1 : 0) - (InStr(Dirs, "s") ? 1 : 0)
	part := side && ahead ? 0.70711 : 1
	PosX += side * gone * part, PosY += ahead * gone * part
	OdoX += side * gone * part, OdoY += ahead * gone * part
	return gone
}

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
	
	; find haste buffs. Normal haste is always left of coconut haste
	haste := 0, coconut_haste := 0
	Loop 14
	{
		x := (A_Index - 1) * 38
		if !IsHaste(pBMArea, x)
			continue
		if haste
		{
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
	bear := 0		; what the form adds to your speed
	Loop 14		; Black Bear's face: tan muzzle, dark eyes, gray fur
	{
		x := (A_Index - 1) * 38
		c1 := Rgb(Gdip_GetPixel(pBMArea, x + 17, 28) & 0xFFFFFF), c2 := Rgb(Gdip_GetPixel(pBMArea, x + 14, 18) & 0xFFFFFF), c3 := Rgb(Gdip_GetPixel(pBMArea, x + 24, 18) & 0xFFFFFF), c4 := Rgb(Gdip_GetPixel(pBMArea, x + 4, 22) & 0xFFFFFF)
		if (c1[1] > 165 && c1[1] - c1[3] > 40 && c1[1] > c1[2] && Max(c2*) < 75 && Max(c3*) < 75 && Max(c4*) < 130 && Max(c4*) > 70 && Max(c4*) - Min(c4*) < 25)
			bear := 4
	}
	for v in ["Brown","Black","Panda","Polar","Gummy","Science","Mother"]
	{
		if (Gdip_ImageSearch(pBMArea, bitmaps["pBMBear" v], , , 25, , 27, 8 + blur, , 2) = 1)
		{
			bear := v = "Gummy" ? 24 : 4
			break
		}
	}
	Gdip_DisposeImage(pBMArea)
	BearForm(bear > 0)
	
	; use movespeed formula on obtained values
	v := ((base_movespeed + (coconut_haste ? 10 : 0) + bear) * (hasty_guard ? 1.1 : 1) * (gifted_hasty ? 1.15 : 1) * (1 + max(0, haste-hasteCap)*0.1) * (haste_plus ? 2 : 1) * (oil ? 1.2 : 1) * (smoothie ? 1.25 : 1))
	
	if !hasteCap
		LiveSpeed(v, (haste ? " + Haste x" haste : "") (coconut_haste ? " + Coconut" : "") (bear ? bear = 24 ? " + Gummy" : " + Bear" : "") (haste_plus ? " + Haste+" : "") (oil ? " + Oil" : "") (smoothie ? " + Smoothie" : ""))
	DllCall("QueryPerformanceCounter", "Int64*", &f := 0)
	static looks := 0, spent := 0
	if (looks < 500 && ++looks) {
		spent += f - s
		if (looks = 500)
			DllCall("QueryPerformanceFrequency", "Int64*", &hz := 1), Log("Reading your boosts takes " Round(spent / looks / hz * 1000, 1) " ms")
	}
	return v
}
