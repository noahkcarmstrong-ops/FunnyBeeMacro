; The token AI. It runs as its own little program next to the macro, so it can think while the macro keeps walking.
; The macro puts a picture in shared memory (lib\Sight.ahk), this looks at it and writes back where the tokens are.
; The network is from Honeywise Macro by AndrewStrong615 (github.com/AndrewStrong615/BSSMACRO, GPL-3), a YOLO11
; made with Ultralytics (AGPL-3). It runs on Microsoft's ONNX Runtime (MIT), on the graphics card if it can.
#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
if A_Args.Length < 2
    ExitApp
OnError((e, m) => (Fail(e.Message " (line " e.Line ")"), 1))
global Mem := 0, OrtTable := 0
Main(A_Args[1], Integer(A_Args[2]))
ExitApp

Fail(why) {
    if Mem
        NumPut("int", -1, Mem, 40), StrPut(SubStr(why, 1, 200), Mem + 3200, 250, "UTF-8")
    ExitApp
}
; Shared memory: 0 state (1 = picture ready, 2 = answer ready), 4 width, 8 height, 12 row length, 16 how many tokens,
; 20 ms it took, 40 -1 broken / 1 graphics card / 2 processor, 64 tokens (6 numbers each), 3200 text, 4096 the picture
Main(name, owner) {
    global Mem
    map := DllCall("OpenFileMapping", "uint", 0xF001F, "int", 0, "str", name, "ptr")
    Mem := map ? DllCall("MapViewOfFile", "ptr", map, "uint", 0xF001F, "uint", 0, "uint", 0, "uptr", 0, "ptr") : 0
    ready := DllCall("OpenEvent", "uint", 0x1F0003, "int", 0, "str", name "e", "ptr"), proc := DllCall("OpenProcess", "uint", 0x100000, "int", 0, "uint", owner, "ptr")
    if (!Mem || !ready || !proc)
        ExitApp
    DllCall("SetPriorityClass", "ptr", DllCall("GetCurrentProcess", "ptr"), "uint", 0x4000)       ; the game goes first
    dir := RegExReplace(A_ScriptDir, "\\lib$") "\eyes\"
    DllCall("SetDllDirectory", "str", dir)
    if !DllCall("LoadLibrary", "str", dir "onnxruntime.dll", "ptr")
        Fail("onnxruntime.dll doesn't load, error " A_LastError)
    shrink := LoadBytes(PrepCode()), judge := LoadBytes(PostCode())
    Ort(3, "int", 3, "astr", "bee", "ptr*", &env := 0)
    Ort(6, "ptr", env)                  ; no telemetry
    Ort(69, "int", 1, "int", 0, "ptr*", &info := 0)
    input := Buffer(1280 * 768 * 3 * 4, 0), dims := Buffer(32), fit := Buffer(16), nums := Buffer(20)
    NumPut("int64", 1, "int64", 3, "int64", 768, "int64", 1280, dims)
    NumPut("float", 1 / 255 / 65536, "float", 114 / 255, "float", 0.35, "float", 1000, "float", 16, nums)
    Ort(49, "ptr", info, "ptr", input, "uptr", input.Size, "ptr", dims, "uptr", 4, "int", 1, "ptr*", &tensor := 0)
    session := 0, kind := 1, slow := 0
    try session := Open(env, dir, true), Look(session, tensor, 0)       ; the first look is always slow
    catch as e
        session := 0, StrPut("graphics card: " SubStr(e.Message, 1, 180), Mem + 3200, 250, "UTF-8")
    if !session
        session := Open(env, dir, false), kind := 2, Look(session, tensor, 0)
    checked := kind = 2
    NumPut("int", kind, Mem, 40)
    both := Buffer(16), NumPut("ptr", ready, "ptr", proc, both)
    loop {
        if DllCall("WaitForMultipleObjects", "uint", 2, "ptr", both, "int", 0, "uint", 0xFFFFFFFF)
            return                      ; the macro closed
        if (NumGet(Mem, 0, "int") != 1)
            continue
        t0 := Now(), w := NumGet(Mem, 4, "int"), h := NumGet(Mem, 8, "int")
        DllCall(shrink, "ptr", Mem + 4096, "int", NumGet(Mem, 12, "int"), "int", w, "int", h, "ptr", input, "int", 1280, "int", 768, "ptr", nums, "ptr", fit)
        read := (p) => DllCall(judge, "ptr", p, "int", 18, "int", 20160, "ptr", nums, "ptr", fit, "int", w, "int", h, "ptr", Mem + 64, "int", 100, "int")
        n := Look(session, tensor, read)
        if (!checked && n > 1) {        ; does the graphics card give the same answer as the processor? Some drivers don't
            first := Sum(n), second := Open(env, dir, false), n2 := Look(second, tensor, read)
            if (Abs(Sum(n2) - first) > 0.1 * Max(first, 1))
                session := second, kind := 2, NumPut("int", 2, Mem, 40), StrPut("the graphics card got other answers", Mem + 3200, 250, "UTF-8")
            else
                DllCall(NumGet(OrtTable, 95 * 8, "ptr"), "ptr", second)
            n := n2, checked := true
        }
        NumPut("int", n, "float", Now() - t0, Mem, 16), NumPut("int", 2, Mem, 0)
    }
}
Sum(n) {
    s := 0
    loop n
        s += NumGet(Mem, 64 + (A_Index - 1) * 24 + 20, "int")
    return s
}
Now() {
    static f := 0, i := DllCall("QueryPerformanceFrequency", "int64*", &f)
    DllCall("QueryPerformanceCounter", "int64*", &t := 0)
    return t * 1000 / f
}
; One function of ONNX Runtime by its place in the table (onnxruntime_c_api.h, that order never changes).
Ort(n, args*) {
    global OrtTable
    if !OrtTable {
        base := DllCall("onnxruntime\OrtGetApiBase", "ptr"), OrtTable := DllCall(NumGet(base, "ptr"), "uint", 18, "ptr")
        if !OrtTable
            throw Error("this onnxruntime.dll is too old")
    }
    args.Push("ptr")
    Check(DllCall(NumGet(OrtTable, n * 8, "ptr"), args*))
}
Check(bad) {
    if !bad
        return
    text := StrGet(DllCall(NumGet(OrtTable, 2 * 8, "ptr"), "ptr", bad, "ptr"), "UTF-8")
    DllCall(NumGet(OrtTable, 93 * 8, "ptr"), "ptr", bad)
    throw Error(text)
}
Open(env, dir, card) {
    Ort(10, "ptr*", &opt := 0), Ort(23, "ptr", opt, "int", 99)
    if card {
        Ort(17, "ptr", opt), Ort(13, "ptr", opt, "int", 0)
        Ort(195, "astr", "DML", "uint", 0, "ptr*", &dml := 0)
        Check(DllCall(NumGet(dml, 0, "ptr"), "ptr", opt, "int", 0, "ptr"))
    } else {
        cores := Integer(EnvGet("NUMBER_OF_PROCESSORS") || 4)
        Ort(24, "ptr", opt, "int", Max(1, Min(6, cores // 2)))         ; leave the rest for the game
        Ort(130, "ptr", opt, "astr", "session.intra_op.allow_spinning", "astr", "0")
    }
    Ort(7, "ptr", env, "wstr", dir "tokens.onnx", "ptr", opt, "ptr*", &session := 0)
    DllCall(NumGet(OrtTable, 100 * 8, "ptr"), "ptr", opt)
    return session
}
Look(session, tensor, read) {
    static inName := Str8("images"), outName := Str8("output0"), ins := Ptr(inName.Ptr), outs := Ptr(outName.Ptr)
    vals := Ptr(tensor), out := Ptr(0)
    Ort(9, "ptr", session, "ptr", 0, "ptr", ins, "ptr", vals, "uptr", 1, "ptr", outs, "uptr", 1, "ptr", out)
    val := NumGet(out, "ptr"), n := 0
    if read
        Ort(51, "ptr", val, "ptr*", &data := 0), n := read(data)
    DllCall(NumGet(OrtTable, 96 * 8, "ptr"), "ptr", val)
    return n
}
Str8(s) {
    b := Buffer(StrLen(s) + 1), StrPut(s, b, "UTF-8")
    return b
}
Ptr(v) {
    b := Buffer(8), NumPut("ptr", v, b)
    return b
}
LoadBytes(text) {
    DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", 0, "uint*", &size := 0, "ptr", 0, "ptr", 0)
    code := DllCall("VirtualAlloc", "ptr", 0, "uptr", size, "uint", 0x3000, "uint", 0x40, "ptr")
    DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", code, "uint*", &size, "ptr", 0, "ptr", 0)
    return code
}
PrepCode() {
    text := ""
    text .= "QVdNY9lBidJBVkyJ2EFVQVRVV1ZIic5TSIPsaESLrCTYAAAARImEJMAAAABNY8CLlCTAAAAARImMJMgAAABNY81MY6Qk4AAAAEiLjCTQAAAASQ+vwcHqHw"
    text .= "OUJMAAAABMi7wk6AAAANH6TInjSGPSSAHQSJlJ9/iJRCRARDngD48QAwAAKcNEie1IY/hNic7R+0Ux7YlcJFhMiePzQQ8QRwTzQQ8QDzHASQ+v2UiJXCQQ"
    text .= "SI0UW0iF234UZg8fRAAA8w8RBIFIg8ABSDnQdfJMicBEi0QkQEjB4BBImUn3/kiJRCQITInYSMHgEEiZSPf/SInHRYXAD45pAgAASItcJAhJY9JMY1QkWE"
    text .= "Ux206NBI0AAAAAiWwkREiJ2E0Pr8pNY9VEiWwkXEjB6D9IiXwkUEgB2EjR+E0B0UiJRCRISIn4So0ciUhjzUjB6D9IjQyLTYnBSAH4SIkMJEjR+EgtAIAA"
    text .= "AEmJwESJ2A8fgAAAAAAxyU2FwEmJ2kkPSchJic0Ptv2LTCREScH9EEGJ/r8AAQAARY1lAUQ7pCTIAAAARQ9N5U1j7UQp90wPr+qJfCQYSIt8JEhNY+RMD6"
    text .= "/iTI2fAID//0kB9UkB9IXJD45vAQAAiUQkHEyJTCQgSIlcJChMiUQkMEiJVCQ4SIm0JLAAAAAPH4AAAAAAMdJNhduLXCQYQbkAAQAASQ9J02YP78CJ30iJ"
    text .= "0Q+21kjB+RCNQQE7hCTAAAAAD03BweECD6/aQSnRQQ+v+UhjycHgAkUPr85JjWwNAEwB4UiYRA+2RQJBD6/WSY10BQBMAeBED7Z+AkQPr8dED6/7RQH4RA"
    text .= "+2eQJFD6/5RQH4RA+2eAJED6/6RQH480EPKsDzD1nB80EPEQJED7Z+AUQPtkUBZg/vwEQPr/tED6/HRQH4RA+2eQFFD6/5RQH4RA+2eAFED6/6RQH4TIt8"
    text .= "JBDzQQ8qwPMPWcHzQw8RBLoPtjYPtglmD+/ARA+2RQAPtgAPr/NED6/HQQ+vyQ+vwkQBxgHxAcFIi0QkCPMPKsFJAcPzD1nB80MPEQT6SYPCBEw5FCQPhd"
    text .= "j+//+LRCQcTItMJCBIi1wkKEyLRCQwSItUJDhIi7QksAAAAEiLfCRQTAEMJIPAAUwBy0kB+DlEJEAPhRT+//+LbCRERItsJFxIi4Qk8AAAAIt8JFiJeASL"
    text .= "fCRARIkoiWgIiXgMSIPEaDHAW15fXUFcQV1BXkFfw4uEJMgAAABMicJEie9EiWQkQEkPr9THRCRYAAAAAMHoHwOEJMgAAADR+EiYSAHQSJlJ9/spx4nFTG"
    text .= "PwifjB6B8B+EyJ59H4QYnF6bX8//8="
    return text
}
PostCode() {
    text := ""
    text .= "QVdBVkFVQVRVV1ZTSIPsOESJhCSQAAAARYXAD47ZAwAASWPYSYnO80EPEFEIQYnXSInZSI00nQAAAABIiRwkSPfbSI0c3QAAAABIweEETInwSIlcJChIif"
    text .= "NNjQQOMclI99tIiVwkIDHbDx+AAAAAAEWF/w+OewEAAE2Jwg8owjHSQbv/////Zg8fhAAAAAAA80EPEAoPL8jzD1/IRA9H2oPCAQ8owUkB8kE513XiRYXb"
    text .= "D4g9AQAA80EPWUEM8w8QDIhEi5QkkAAAAEiLfCQoQQHKTWPS8w8s0PNBDxBBEPMPWcjzRA8s8fNCDxAMkPMPWcjzRA8s6fNBDxAMOEiLfCQg8w9ZyPNBD1"
    text .= "kEOPNEDyzh8w8s6IXbD47GAgAARIlcJAhMi5QkuAAAADH/iVQkDEyJRCQQSIlMJBjrEw8fQACDxwFJg8IYOd8PhIECAABBiwpFi1oERYtCDEUDQghFAeBE"
    text .= "KfFFKetBAehIY8lNY9tBjVADQQ9J0EgPr8lND6/bwfoCSGPSSA+v0kwB2UiNDIlIjQyJSI0UkkjB4QJIweICSDnRfZpEi1wkCItUJAxMi0QkEEiLTCQYQT"
    text .= "lSFH01OfsPhBwCAABEjRR/SIu8JLgAAABFAdJNY9JOjRSXRYkyRYlqBEWJYghBiWoMRYlaEEGJUhRIg8EBSYPABEg5DCQPhWr+//9Mi4wkoAAAAEiLlCS4"
    text .= "AAAAhdsPjuEBAAAxyUyNajBEjWEBQTncD43xAAAADx+AAAAAAI0ESQHASJhIweACSI0sAkyNRAIYjUP+RItVDIt1ACnIRItdBEQDVQhIAchIjQRASY18xQ"
    text .= "DrD2aQSYPAGEw5xw+ElQAAAEWLeAiJ8UWJ3kErCEUrcARIY8lFAddFA3gMTWP2QY1HA0EPScdID6/JTQ+v9sH4AkiYSA+vwEwB8UiNDIlIjQyJSI0EgEjB"
    text .= "4QJIweACSDnBfaFBi0AUOUUUSQ9N6ESNQ/9IY9tIjQRbTI0UwjHADx9EAABBi0wC6IlMBQBIg8AESIP4GHXtRYXAD46vAAAARInDRTHkSWPMRI1hAUE53A"
    text .= "+MFv///0GJ2IXbD46OAAAASGPDTGOcJKgAAABMY5QksAAAAEiJ0UiNBEBIjRzCDx9EAABBixGLAUiDwRhJY3EIweIEKdBImEkPr8NImUj3/olB6EGLUQSL"
    text .= "QexJY3EMweIEKdBImEkPr8JImUj3/olB7EhjQfBJY3EISQ+vw0iZSPf+iUHwSGNB9EljcQxJD6/CSJlI9/6JQfRIOct1lUiDxDhEicBbXl9dQVxBXUFeQV"
    text .= "/DkESLXCQIi1QkDEyLRCQQSItMJBg5nCTAAAAAD4QE/v//id+DwwHpzf3//0UxwOu8QYnY67c="
    return text
}
/*
gcc -O2 -c -fno-stack-protector -fno-asynchronous-unwind-tables -fcf-protection=none -fno-tree-vectorize -fno-jump-tables -fno-tree-loop-distribute-patterns
(* prep: shrinks the picture to the size the AI wants (keeps the shape, gray borders) as red, green, blue planes.
   post: reads the AI's answer, keeps the sure ones and drops doubles. No constants in memory, so it needs no relocation. *)
typedef unsigned char u8;
#define F(n) __attribute__((ms_abi,section(".text." #n)))
int F(a) prep(const u8*src,int stride,int W,int H,float*out,int DW,int DH,const float*k,int*info){
  int w=DW,h=(int)(((long long)H*DW+W/2)/W); if(h>DH){h=DH;w=(int)(((long long)W*DH+H/2)/H);}
  int px=(DW-w)/2,py=(DH-h)/2; long long n=(long long)DW*DH; float g=k[1],m=k[0];
  for(long long i=0;i<n*3;i++){out[i]=g;__asm__ volatile("":::"memory");}
  long long sx=((long long)W<<16)/w,sy=((long long)H<<16)/h;
  for(int y=0;y<h;y++){
    long long fy=y*sy+sy/2-32768; if(fy<0)fy=0; int y0=(int)(fy>>16),y1=y0+1<H?y0+1:y0,b=(int)((fy>>8)&255);
    const u8*r0=src+(long long)y0*stride,*r1=src+(long long)y1*stride; float*o=out+(long long)(y+py)*DW+px;
    for(int x=0;x<w;x++){
      long long fx=x*sx+sx/2-32768; if(fx<0)fx=0; int x0=(int)(fx>>16),x1=x0+1<W?x0+1:x0,a=(int)((fx>>8)&255);
      const u8*p=r0+x0*4,*q=r0+x1*4,*s=r1+x0*4,*t=r1+x1*4;
      int w0=(256-a)*(256-b),w1=a*(256-b),w2=(256-a)*b,w3=a*b;
      o[x]=(float)(p[2]*w0+q[2]*w1+s[2]*w2+t[2]*w3)*m;
      o[x+n]=(float)(p[1]*w0+q[1]*w1+s[1]*w2+t[1]*w3)*m;
      o[x+2*n]=(float)(p[0]*w0+q[0]*w1+s[0]*w2+t[0]*w3)*m;
    }
  }
  info[0]=px;info[1]=py;info[2]=w;info[3]=h; return 0;
}
(* out rows: x y w h kind score second-kind, all in picture pixels x16 and score x1000 *)
int F(b) post(const float*p,int classes,int boxes,const float*k,const int*info,int W,int H,int*res,int max){
  int n=0;
  for(int i=0;i<boxes;i++){
    float best=k[2]; int c=-1;
    for(int j=0;j<classes;j++){float v=p[(long long)(4+j)*boxes+i]; if(v>best){best=v;c=j;}}
    if(c<0)continue;
    int s=(int)(best*k[3]),x=(int)(p[i]*k[4]),y=(int)(p[boxes+i]*k[4]),w=(int)(p[2LL*boxes+i]*k[4]),h=(int)(p[3LL*boxes+i]*k[4]);
    int at=n,drop=0;
    for(int q=0;q<n;q++){int*r=res+q*6;long long dx=r[0]-x,dy=r[1]-y,R=(r[2]+r[3]+w+h)/4;
      if((dx*dx+dy*dy)*100<R*R*20){ if(r[5]>=s)drop=1; else at=q; break; } }
    if(drop)continue;
    if(at==n){ if(n==max)continue; n++; }
    int*r=res+at*6; r[0]=x;r[1]=y;r[2]=w;r[3]=h;r[4]=c;r[5]=s;
  }
  (* a better one may have taken a place next to another: once more *)
  for(int a=0;a<n;a++)for(int b=a+1;b<n;b++){int*r=res+a*6,*t=res+b*6;long long dx=r[0]-t[0],dy=r[1]-t[1],R=(r[2]+r[3]+t[2]+t[3])/4;
    if((dx*dx+dy*dy)*100<R*R*20){ int*l=r[5]>=t[5]?t:r; for(int i=0;i<6;i++)l[i]=res[(n-1)*6+i]; n--; a=-1; break; } }
  for(int a=0;a<n;a++){int*r=res+a*6; r[0]=(int)((long long)(r[0]-info[0]*16)*W/info[2]);r[1]=(int)((long long)(r[1]-info[1]*16)*H/info[3]);
    r[2]=(int)((long long)r[2]*W/info[2]);r[3]=(int)((long long)r[3]*H/info[3]);}
  return n;
}
*/
