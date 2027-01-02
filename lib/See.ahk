; How the macro looks at the game. Normally it takes a piece of the screen, which is the fastest way.
; If our menu or card is in front of that piece, it asks Windows for Roblox's own picture instead,
; so our windows can stay visible on streams without ever getting in the way.
global SawThrough := false              ; was the last look Roblox's own picture?
global SeeMs := 0                       ; how long that picture takes here
global ShrinkCode := 0, BarCode := 0
global Through := ""                    ; does Roblox's own picture work here? "" = not tested yet

Grab(spec) {                            ; "x|y|w|h", returns a bitmap
    b := StrSplit(spec, "|"), x := Integer(b[1]), y := Integer(b[2]), w := Integer(b[3]), h := Integer(b[4])
    if (UiSize = 1)
        return GrabReal(x, y, w, h)
    ; the game's buttons are bigger here, so shrink the picture to the size the macro knows
    rx := windowX + Round((x - windowX) * UiSize), ry := windowY + Round((y - windowY) * UiSize)
    big := GrabReal(rx, ry, Max(1, Round(w * UiSize)), Max(1, Round(h * UiSize)))
    small := Gdip_CreateBitmap(w, h), bw := Gdip_GetImageWidth(big), bh := Gdip_GetImageHeight(big)
    if !ShrinkCode
        LoadShrinkCode()
    Gdip_LockBits(big, 0, 0, bw, bh, &s1, &p1, &d1), Gdip_LockBits(small, 0, 0, w, h, &s2, &p2, &d2)
    DllCall(ShrinkCode, "ptr", p1, "int", s1 // 4, "int", bw, "int", bh, "ptr", p2, "int", s2 // 4, "int", w, "int", h)
    Gdip_UnlockBits(big, &d1), Gdip_UnlockBits(small, &d2), Gdip_DisposeImage(big)
    return small
}
GrabReal(x, y, w, h) {                  ; real screen pixels
    global SawThrough
    SawThrough := false
    if (InFront(x, y, w, h) && SeeThrough())
        if (bmp := FromRoblox(x, y, w, h)) {
            SawThrough := true
            return bmp
        }
    return Gdip_BitmapFromScreen(x "|" y "|" w "|" h)
}
; Windows can show everything bigger (125%, 150%...), and then Roblox draws its buttons bigger too. The
; pollen bar is always 220 wide at normal size, so its real width gives the size on this PC.
FindUiSize() {
    global UiSize := 1
    if (!IsNumber(S["BarLeft"]) || !IsNumber(S["BarRight"]) || S["BarRight"] - S["BarLeft"] < 100)
        return
    size := (S["BarRight"] - S["BarLeft"]) / 220
    near := Round(size * 20) / 20       ; Windows uses steps like 125%, so 1.254 really is 1.25
    if (Abs(size / near - 1) < 0.012)
        size := near
    UiSize := Round(Max(0.5, Min(4, size)), 3)
}
; Finds the honey and pollen boxes without any help, on any monitor, window and button size. It measures
; their edges: both boxes, all four distances and the light frames around them have to fit together.
FindBar(requireFresh := false) {
    static out := Buffer(20)
    if !(hwnd := WinExist(S["Target"]))
        return false
    if !BarCode
        LoadBarCode()
    WinGetClientPos &x, &y, &w, &h, hwnd
    wide := w - Mod(w, 2), tall := Min(h, 200)
    if (wide < 200 || tall < 60)
        return false
    loop 8 {
        bmp := GrabReal(x, y, wide, tall)
        Gdip_LockBits(bmp, 0, 0, wide, tall, &stride, &scan0, &data)
        hit := DllCall(BarCode, "ptr", scan0, "int", stride // 4, "int", wide, "int", tall, "ptr", out, "int")
        Gdip_UnlockBits(bmp, &data), Gdip_DisposeImage(bmp)
        if hit {
            top := NumGet(out, 0, "int"), l := NumGet(out, 4, "int"), r := NumGet(out, 8, "int"), size := NumGet(out, 12, "int") / 1000
            if (S["BarLeft"] != l || S["BarRight"] != r || S["BarY"] != top + 2) {
                S["BarLeft"] := l, S["BarRight"] := r, S["BarY"] := top + 2
                SetTimer(SaveSettings, -700)
                Log("Found the pollen bar: window " w "x" h ", buttons x" size ", bar " l " to " r " at " top)
            }
            FindOffset()
            return true
        }
        Sleep 250                       ; something bright behind it, look again
    }
    Log("Couldn't find the pollen bar in a " w "x" h " window")
    return !requireFresh && IsNumber(S["BarLeft"]) && IsNumber(S["BarRight"]) && IsNumber(S["BarY"])
}
PointAt(x, y) => MouseMove(Round(x * UiSize), Round(y * UiSize), 0)
OurWindows() {
    out := []
    for win in [Menu1, Hud, PopUi.gui] {
        if (!win || !WinExist(win) || !DllCall("IsWindowVisible", "ptr", win.Hwnd) || WinGetMinMax(win) = -1)
            continue
        win.GetPos(&x, &y, &w, &h)
        out.Push([x, y, w, h, win = Hud])
    }
    return out
}
InFront(x, y, w, h) {
    whole := w > RealW * 0.9 && h > RealH * 0.9
    for r in OurWindows() {
        if (r[5] && whole && S["HudCorner"] = "Bottom left" && SeeMs > 40)
            continue                    ; slow PC: only a few tokens could be under the card there, speed matters more
        if (x < r[1] + r[3] && x + w > r[1] && y < r[2] + r[4] && y + h > r[2])
            return true
    }
    return false
}
; Roblox's own picture of its window, whatever is on top of it.
FromRoblox(x, y, w, h) {
    static mdc := 0, hbm := 0, old := 0, size := ""
    if !(hwnd := WinExist(S["Target"]))
        return 0
    try WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    catch
        return 0
    if (size != cw "x" ch) {
        if mdc
            SelectObject(mdc, old), DeleteObject(hbm), DeleteDC(mdc)
        mdc := CreateCompatibleDC(), hbm := CreateDIBSection(cw, ch, mdc), old := SelectObject(mdc, hbm), size := cw "x" ch
    }
    if !DllCall("PrintWindow", "ptr", hwnd, "ptr", mdc, "uint", 3)      ; 3 = the inside of the window, drawn by the graphics card
        return 0
    ; Field scans already cover the client. Avoid allocating and copying a second full-size DIB.
    if (x = cx && y = cy && w = cw && h = ch) {
        SelectObject(mdc, old)
        try return Gdip_CreateBitmapFromHBITMAP(hbm)
        finally SelectObject(mdc, hbm)
    }
    cut := CreateCompatibleDC(), part := CreateDIBSection(w, h, cut), was := SelectObject(cut, part)
    BitBlt(cut, 0, 0, w, h, mdc, x - cx, y - cy)
    bmp := Gdip_CreateBitmapFromHBITMAP(part)
    SelectObject(cut, was), DeleteObject(part), DeleteDC(cut)
    return bmp
}
; Checks once that this picture is real: it has to match the screen where nothing covers it.
SeeThrough() {
    global Through, SeeMs
    static testing := false
    if (Through != "" || testing)
        return Through = true
    testing := true
    UpdateWindow()
    same := all := 0, ms := 0
    loop 3 {
        t0 := A_TickCount
        a := FromRoblox(windowX, windowY, RealW, RealH), ms := A_TickCount - t0
        if !a
            break
        b := Gdip_BitmapFromScreen(windowX "|" windowY "|" RealW "|" RealH), own := OurWindows()
        loop 400 {
            px := Mod(A_Index * 97 + 13, RealW), py := Mod(A_Index * 61 + 7, RealH), hit := false
            for r in own
                if (windowX + px >= r[1] - 8 && windowX + px < r[1] + r[3] + 8 && windowY + py >= r[2] - 8 && windowY + py < r[2] + r[4] + 8)
                    hit := true
            if hit
                continue
            all++, same += Diff(Gdip_GetPixel(a, px, py) & 0xFFFFFF, Gdip_GetPixel(b, px, py) & 0xFFFFFF) < 40
        }
        Gdip_DisposeImage(a), Gdip_DisposeImage(b)
    }
    Through := all > 200 && same / all > 0.8 && ms < 90
    Log("Seeing through our own windows: " (Through ? "works" : "doesn't work here, so they hide from captures when they're in the way") " (" (all ? Round(same * 100 / all) : 0) "% match, " ms " ms)")
    SeeMs := ms, testing := false
    return Through
}
; Visible on streams and screen shares, always, if the macro can see through its windows. Only if
; that doesn't work on this PC does a window in the way get left out while the macro runs.
StreamCheck() {
    if (Running && Through = "" && WinActive(S["Target"]))
        SeeThrough()
    Capture(Menu1, Through = true || !(Running && WinGetMinMax(Menu1) != -1))
    if Ui.back
        Capture(Ui.back, Through = true || !(Running && WinGetMinMax(Menu1) != -1))
    if PopUi.gui
        Capture(PopUi.gui, Through = true || !Running)
    Capture(Hud, Through = true || !(Running && (S["HudCorner"] = "Top left" || S["HudCorner"] = "Bottom right")))
}
Capture(win, seen) {
    static last := Map()
    if (last.Has(win.Hwnd) && last[win.Hwnd] = seen)
        return
    last[win.Hwnd] := seen
    DllCall("SetWindowDisplayAffinity", "ptr", win.Hwnd, "uint", seen ? 0 : 0x11)
}
LoadShrinkCode() {
    global ShrinkCode
    text := ""
    text .= "QVdJY8BJic9BidJBVkmJxkjB4BBBVUiZQVRVV1ZTSIPsWEhjjCTQAAAATGOEJNgAAABEiYwkuAAAAEj3+UiJRCQwSWPBSMHgEEiZSff4i5Qk2A"
    text .= "AAAIXSD47CAQAASIt0JDBNY9pFMcAx20hjvCTIAAAAQY1u/0yNLLUAAAAATI0kNkSJzkiJfCRASMHnAoPuAUiJfCQ4SIu8JMAAAACJdCRMSI08"
    text .= "j0iNDABIicpMiflJicdMidhmLg8fhAAAAAAATYn6SQHXScH6Ek2J+UnB+RJNY9JEOYwkuAAAAEQPTkwkTEwPr9BNY8lMD6/Ig7wk0AAAAABKjT"
    text .= "SRTIuUJMAAAABOjRyJT40UgkyLTCQwD47oAAAAiVwkSEyJfCQQSIlUJBhIiXwkCEyJRCQgSIlEJChIiYwkoAAAAA8fgAAAAABLjQQMTInJSMH4"
    text .= "EkjB+RJBOcZIY8kPTsVEiwSOQYsci00B6UmDwgRImIsUhkGLDINEicBBgeD/AP8AD7bEQYnHD7bHgeP/AP8AD7b9RY18BwIPtsZFjYQYAgACAI"
    text .= "Hi/wD/AEQB+EQBwoHh/wD/AAH4AcrB6ALB6gLB4AiB4v8A/wAJ0A0AAAD/QYlC/Ew5VCQID4Vp////i1wkSEyLfCQQSItUJBhIi3wkCEyLRCQg"
    text .= "SItEJChIi4wkoAAAAEiLdCRAg8MBSQHXSQHwSIt0JDhIAfc5nCTYAAAAD4Wh/v//SIPEWDHAW15fXUFcQV1BXkFfww=="
    ShrinkCode := LoadCode(text)
}
/*
(* Shrinks a picture: every new pixel is the average of 4 spots of the old one. *)
__attribute__((ms_abi,section(".text.a"))) int shrink(const unsigned*s,int sp,int sw,int sh,unsigned*d,int dp,int dw,int dh){
  long long fx=((long long)sw<<16)/dw,fy=((long long)sh<<16)/dh;
  for(int y=0;y<dh;y++){int y0=(int)((y*4+1)*fy>>18),y1=(int)((y*4+3)*fy>>18);if(y1>=sh)y1=sh-1;
    const unsigned*a=s+(long long)y0*sp,*b=s+(long long)y1*sp;unsigned*o=d+(long long)y*dp;
    for(int x=0;x<dw;x++){int x0=(int)((x*4+1)*fx>>18),x1=(int)((x*4+3)*fx>>18);if(x1>=sw)x1=sw-1;
      unsigned p=a[x0],q=a[x1],r=b[x0],t=b[x1];
      unsigned rb=(((p&0xff00ff)+(q&0xff00ff)+(r&0xff00ff)+(t&0xff00ff)+0x20002)>>2)&0xff00ff;
      unsigned g=(((p>>8&255)+(q>>8&255)+(r>>8&255)+(t>>8&255)+2)>>2)<<8;
      o[x]=0xff000000u|rb|g;}}
  return 0;}
*/
LoadBarCode() {
    global BarCode
    text := ""
    text .= "QVdMY/pEicpBVkFVQVRBvK8AAABVSWPoRYnlV4noQYnsVsHoH1Np3Qz+//8B6NH499hIg+xoiVwkWEyJfCRASImMJLAAAABLjQw/iUQkTDHAQb"
    text .= "jIAAAARDnCRA9OwkSJRCQ8g/oCD47LBAAAQbsCAAAASIlMJFBFMf9Ii7wk0AAAAIlEJFxEidtJicuJlCTIAAAAQYneRIn6Dx+AAAAAAEWF5A+I"
    text .= "zwIAAEiLhCSwAAAAMcmJVCQYMdtMiVwkEEUx/0G4/////zH2To0MmMdEJCwAAAAAMcBFMdLHRCQoAAAAAEGJy8dEJCT/////x0QkOAAAAADHRC"
    text .= "QMAAAAAMdEJDQAAAAAx0QkMP////9EiXQkHOsvDx9AAEQ52nQXQYnGQYP7AQ+ENgEAAEGJ8EWJ14nDicZIjUgBSDnFdEpIichBidO6/////0E5"
    text .= "xH4qQYsMgUGJzg+21Q+2yUHB7hBFD7b2QTnWQQ9O1jnKD0/RRDnqD53CD7bSSIXAdZwx9kiNSAFIOcV1totEJAyLVCQYTItcJBBEi3QkHIXAD4"
    text .= "TXAQAAhdIPhecBAABEiTeJwotcJEyLRCQwAdiJRwSLRCQ0AdiJRwiLRCQ4iUcMSItEJEBBg8YBSQHDRDl0JDwPj77+//9Ii7wk0AAAAEGJ10iL"
    text .= "TCRQi0QkXIuUJMgAAABEiX8QQYP/AQ+PJQMAAIPAAYP4A3Qwg/gDD4+FAQAAg/gBD4TLAgAAQb3DAAAAg/oCD484/v//SIuEJNAAAADHQBAAAA"
    text .= "AAi1QkPLgDAAAAQb2lAAAA6fr9//9mDx+EAAAAAABBicJBKfKJxkWFwA+Iw/7//4nZRCnBRGnZ6AMAAIlMJCBJY8tBwfsfSGnJlSBPCUjB+SNE"
    text .= "KdlEjZmo/f//QYH7EA4AAA+HpgAAAEFp8tAHAABEjRxJRDneD4ySAAAAQWn36AMAAESNHIlBweMCRDnefH5EadmwBAAATWnb001iEEnB6yZBjb"
    text .= "NABgAARItcJFiJdCRIQWnw6AMAAEQB3kRr2cVBAfNEid733kEPSPM5dCRIfDxp8+gDAABEi1wkWEQB3kRp2en+//9BAfNEid733kEPSPM5dCRI"
    text .= "fBVEi1wkJEWF2w+JmwAAAA8fgAAAAACDfCQgeH4xi0wkDIXJdSlEiXwkLESJ9olcJChEiUQkJOm//f//Dx8AhdIPhEv+///pXf7//w8fAESJ9u"
    text .= "mk/f//g8IBg/oED4Uv/v//6Q3+//+D+AUPhCUBAACD+AcPhAkBAACD+AQPhVQBAABBvc0AAACD+gIPj6H8//+4BQAAAEiLvCTQAAAAx0cQAAAA"
    text .= "AOkv/v//QYnLaXQkLOgDAABBweMEQSnLRDneD4xR////RItcJEhDjTRbRItcJCiJdCRIi3QkJEEp82nxI////0Vp2+gDAABBAfNEid733kQPSd"
    text .= "6LdCRIRQHbQTnzD48P////RGlcJCToAwAAi3QkWGnJ8QAAAEEB80QB2UGJy0H320EPScsByTlMJEgPjOD+//9Ei1wkKItMJCCJXCQ0i3QkJMdE"
    text .= "JAwBAAAARAHZRIlEJDAp8Wnx6AMAAEhjzsH+H0hpyW/JTUpIwfknSYnLQSnzicZEiVwkOOl4/P//McBIg8RoW15fXUFcQV1BXkFfw0G9mwAAAI"
    text .= "P6Ag+Pjvv//7gGAAAA6ej+//8PH4QAAAAAAEG9uQAAAIP6Ag+Pbfv//7gCAAAA6cf+//8PH4AAAAAAQb3XAAAAuAYAAACD+gIPj0j7//+4BwAA"
    text .= "AOmi/v//ZpC4AQAAAOuHSIu8JNAAAADHRxAAAAAA6cD8//8="
    BarCode := LoadCode(text)
}
/*
(* Finds the honey and pollen boxes. out: top row, pollen left and right from the middle, size x1000, rows. *)
static inline int ab(int v){return v<0?-v:v;}
__attribute__((ms_abi,section(".text.a"))) int bar(const unsigned*px,int pitch,int W,int H,int*out){
  for(int t=0;t<7;t++){
    int th=t==0?175:t==1?185:t==2?195:t==3?165:t==4?205:t==5?155:215,rows=0,mid=0;
    if(H>200)H=200;
    for(int y=2;y<H;y++){
      const unsigned*p=px+(long long)y*pitch; int s1=-1,e1=0,ok=0; int run=0,prevlight=0,start=0,lit=0;
      (* two dark runs with light on both sides; the first is honey, the second pollen *)
      int ds=-1,de=0,dl=0,hs=-1,he=0,hl=0; 
      for(int x=0;x<=W;x++){
        int l=-1; if(x<W){unsigned c=p[x];int R=c>>16&255,G=c>>8&255,B=c&255,m=R<G?R:G;if(B<m)m=B;l=m>=th;}
        if(x==0){lit=l;start=0;continue;}
        if(l==lit)continue;
        int len=x-start;
        if(lit==1){ (* a light run ended: does it close the dark run before it? *)
          if(ds>=0){int n=de-ds,u=n*1000/220;
            if(u>=600&&u<=4200&&len*1000*2>=3*u){
              int tol=1600+1200*u/1000, L=ds*1000-W*500,Rr=de*1000-W*500;
              if(dl*1000>=20*u&&ab(L-59*u)<=tol&&ab(Rr-279*u)<=tol&&hs>=0&&hl*1000>=15*u&&ab((he-hs)*1000-221*u)*2<=tol*3&&ab(hs*1000-W*500+241*u)*2<=tol*3){ok=1;s1=ds;e1=de;run=(n+he-hs)*1000/441;}
            }
            if(n>120&&!ok){hs=ds;he=de;hl=dl;}
          }
          prevlight=len;
        } else {ds=start;de=x;dl=prevlight;}
        lit=l;start=x;
      }
      if(ok){if(!rows){out[0]=y;}rows++;if(rows==1||rows==4){out[1]=s1-W/2;out[2]=e1-W/2;out[3]=run;}}
      else if(rows)break;
    }
    out[4]=rows; if(rows>=2)return 1;
  }
  return 0;}
*/
