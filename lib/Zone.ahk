; Starting right where you stand. The macro doesn't know how you got here, so it works everything out by
; looking: the flowers grow in straight rows, so their angle gives the camera angle. The game's messages
; give the zone. The edges give your spot. And what's around the field gives the way home.
global YawCode := 0, DegPx := 0, NoWayHome := false, LastSee := [], CamTime := 0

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
    for step in HOMES[field]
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
FaceKnownWay(field, halfOnly) {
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
    if (scores[best] < 0.33 || scores[best] - next < (scores[best] < 0.45 ? 0.2 : 0.12) || (halfOnly && Mod(best, 2) = 0))
        return false
    Turn(best = 4 ? -2 : (best - 1) * 2)
    Wait(250)
    return Straight() && Alike(ViewNow(), want) > 0.3       ; really facing it now?
}
Straight() {
    y1 := ReadYaw()
    return y1.sure < 2.8 || Abs(y1.angle) < 8
}
; Works out the zone, the camera and your spot. Returns the zone's name, or throws with what's wrong.
FindZone(&guessed) {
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
    name := ""
    loop 4 {
        if ((name := FieldFromMessages()) != "")
            break
        Wait(500)
    }
    if (name = "") {                    ; no message yet: does it look like a zone we know?
        best := 0.55
        loop 4 {
            Wait(220), look := ViewNow()
            for f in FIELDS
                if ((v := KnownView(f)) != "" && (s1 := Alike(look, v)) > best)
                    best := s1, name := f
            Turn(2)
        }
    }
    t0 := A_TickCount
    while (name = "" && A_TickCount - t0 < 14000)
        Wait(700), name := FieldFromMessages()
    guessed := name = ""
    if guessed {
        name := S["Field"]
        Log("No sign of the zone's name, so going with " name " from the menu")
    }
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
    Cam := RouteCam := FieldCam(name), ViewKnown := true, NoWayHome := !known, CamTime := A_TickCount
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
    name := FindZone(&guessed)
    if (S["Field"] != name)
        SlideTo("Field", name)
    if (S["SprinklerKey"] != "" && S["SprinklerKey"] != "0" && S["Sprinkler"] != "None")
        PlaceSprinklers(Here)
    UpdateBoosts()
    if (!ReadyToSell() && !Farm(guessed))
        return false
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
        if (A_TickCount - t0 > 1200000)
            throw StopRun("I stopped so you keep your pollen. Your bag is still full.")
    }
    PausedMs += A_TickCount - t0
    return AtHome := true
}
; Somebody bumped the camera while farming? Straighten it and find the right way again.
CheckCamera(place) {
    global CamTime, Cam, RouteCam, PosX, PosY, FixCount, NoWayHome
    if (A_TickCount - CamTime < 7000)
        return
    CamTime := A_TickCount
    loop 2 {
        y1 := ReadYaw()
        if (y1.sure < 5 || Abs(y1.angle) < 4)
            return
        Steer(""), Wait(150)
    }
    Log("The camera got turned (" y1.angle " degrees). Fixing it")
    Status("Straightening the camera")
    if !AlignCamera()
        return
    square := Abs(place.long - place.wide) < 2
    if !square && Sideways(place)
        Turn(2), Wait(200)
    FixCount := -1, PosX := PosY := 0, Settle()
    if FaceKnownWay(Stat.field, !square)
        FixCount := -1, PosX := PosY := 0, Settle()
    else
        NoWayHome := true
    Cam := RouteCam := FieldCam(Stat.field), CamTime := A_TickCount
    HoldMouse()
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
