; Staying alive. Every look at the field also looks for mobs (the HP bar over their head tells where
; they are and how far) and at your own health bar in the top right corner. If something gets close,
; everything else waits: it runs a path that keeps the most distance, inside the field, while your
; bees do the fighting. It never resets to get away.
global Foes := [], Health := 1, HurtTime := 0, MobCode := 0, SprinklersDue := false, FoeTime := 0, MondoUntil := 0

; Called by LookAround with the picture it already has, so this costs next to nothing.
LookForMobs(scan0, stride) {
    global Foes, Health, HurtTime, FoeTime
    static found := Buffer(16 * 12), hpNow := Buffer(4)
    if !MobCode
        LoadMobCode()
    n := DllCall(MobCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight, "int", offsetY, "ptr", found, "int", 12, "ptr", hpNow, "int")
    now := A_TickCount, old := Foes, seen := []
    loop n {
        o := (A_Index - 1) * 16, x1 := NumGet(found, o, "int"), x2 := NumGet(found, o + 4, "int"), y := NumGet(found, o + 8, "int")
        z := 12.6 * 140 * windowHeight / 1009 / (x2 - x1 + 1)       ; how far from the camera, in tiles
        side := ((x1 + x2) / 2 - windowWidth / 2) / Lens.f * z
        ahead := z * (Lens.c + (windowHeight / 2 - y) / Lens.f * Lens.s) - Lens.back
        seen.Push({x: PosX + side, y: PosY + ahead, boss: NumGet(found, o + 12, "int"), last: now, ghost: false})
        FoeTime := now
        if (seen[seen.Length].boss && Stat.field = "Mountain Top")
            MondoSeen()
    }
    for new1 in seen {                  ; a mob we already knew just moved, so forget its old spot
        best := 0, bestFar := 99
        for i, foe in old {
            far := Sqrt((new1.x - foe.x) ** 2 + (new1.y - foe.y) ** 2)
            if (foe.ghost || far < bestFar && far < 3 + (now - foe.last) / 1000 * 9)
                best := i, bestFar := foe.ghost ? -1 : far
        }
        if best
            old.RemoveAt(best)
    }
    for foe in old                      ; one that went behind the camera is still there, a little closer
        if (now - foe.last < (foe.ghost ? 900 : foe.y < PosY - 4 ? 1800 : 500))
            seen.Push(foe)
    hp := NumGet(hpNow, "int") / 1000
    if (hp < Health - 0.035) {
        HurtTime := now
        if !seen.Length                 ; hit by something we can't see: get away from this spot
            seen.Push({x: PosX, y: PosY + 0.3, boss: 0, last: now, ghost: true})
        Log("Ouch! Health " Round(hp * 100) "%")
    }
    Health := hp, Foes := seen
}
; Mondo Chick comes every hour and stays until quarter past at most. Only believed after a few looks.
MondoSeen() {
    global MondoUntil
    static looks := 0, last := 0
    minute := Integer(FormatTime(A_NowUTC, "m"))
    looks := A_TickCount - last < 3000 ? looks + 1 : 1, last := A_TickCount
    if (looks >= 4 && minute < 16 && A_TickCount > MondoUntil)
        MondoUntil := A_TickCount + (16 - minute) * 60000, Log("Mondo Chick is here")
}
; Mobs that are too close. The weaker you are, the more room you get.
Threats() {
    near := []
    for foe in Foes {
        side := foe.x - PosX, ahead := foe.y - PosY
        if (Sqrt(side ** 2 + ahead ** 2) < (foe.boss ? 14 : 5.2 + (1 - Health) * 6))
            near.Push({side: side, ahead: ahead, boss: foe.boss, ghost: foe.ghost})
    }
    return near
}
; Would this spot bring us next to a mob?
Risky(x, y) {
    if (Health < 0.35 && Foes.Length)
        return true
    for foe in Foes
        if (Sqrt((foe.x - x) ** 2 + (foe.y - y) ** 2) < (foe.boss ? 13 : 4.6))
            return true
    return false
}
Dodge(place) {
    global DangerShots
    dodged := false
    loop 12 {
        near := Threats()
        if !near.Length
            break
        if (S["Debug"] && DangerShots < 30 && !dodged)
            DangerShots++, Snapshot("danger-" Format("{:02}", DangerShots))
        Status(near[1].boss ? "Boss! Keeping away" : near[1].ghost ? "Got hit! Moving away" : "Mob! Keeping away")
        best := BestEscape(near, place)
        if (best = "")
            break
        Move(best, 1.3), dodged := true
        LookAround()
        if PromptBlue() > 20
            break
    }
    return dodged
}
; Are we standing in a field? The game's messages alone can't tell: a red one can also mean the
; sprinklers are too close together.
OnGrass() {
    LookAround()
    return GrassTotal() > 3
}
LoadMobCode() {
    global MobCode
    text := ""
    text .= "QVdBVkFVQVRVV1ZTSIPseESJjCTYAAAAi4Qk2AAAAEiJjCTAAAAATIuMJPgAAACJlCTIAAAARImEJNAAAAA95gAAAA+ORwsAAI2Qfv///0SJwE"
    text .= "SLhCTIAAAAx0QkIGQAAACD6C1rvCTIAAAAZYlUJGhBvR8AAACJRCRsi4QkyAAAAEH32EG+6AAAAE1jwMdEJFwAAAAAQb9GAAAAAcCJfCRUSIu8"
    text .= "JMAAAACJRCRYSJhIjQyFAAAAAGuEJMgAAABkSIlMJGBImEiNBIdKjTyFAAAAAEiJfCQYSIlEJEAPHwCBvCTQAAAAQAEAAA+OZwcAALgTAQAARI"
    text .= "tEJCBIi1QkQESLZCRsQYnB6xNmDx9EAABBg8EDRTnMD447BwAASWP5ixy6SI0MvQAAAACJ2A+290QPttNEievB6BBBifMPtsApw4PoHw9Iw0SJ"
    text .= "8ynzQYHr6AAAAEQPSNtEiftEKdNBg+pGRA9I00Q52EEPTMOD+Bp/nkGD+hp/mItcCgSJ2A+290QPttNEievB6BBBifMPtsApw4PoHw9Iw0SJ8y"
    text .= "nzQYHr6AAAAEQPSNtEiftEKdNBg+pGRA9I00Q52EEPTMOD+BoPj0n///9Bg/oaD48/////i1wKCInYD7b3RA+200SJ68HoEEGJ8w+2wCnDg+gf"
    text .= "D0jDRInzKfNBgevoAAAARA9I20SJ+0Qp00GD6kZED0jTRDnYQQ9Mw4P4Gg+P8P7//0GD+hoPj+b+//9IY3QkXIX2fm5Ii4Qk6AAAAEjB5gRIAc"
    text .= "ZmDx9EAABEixBFjVr6RTnLf0REi1gEQY1bBkQ5y3w3RInbi2gIRCnTTGPTwfsfTWnSVlVVVUnB6iBBKdpGjVQVB0U5wnwQRDnFD46iCAAADx+A"
    text .= "AAAAAEiDwBBIOcZ1p0WNUQJBg/kBD47ZCAAASIkMJEGNWf9Ig+8FSGPbRIscmkSJ7USJ2ESJ2UUPttvB6BAPtvUPtsApxYPoHw9IxUSJ9Sn1ge"
    text .= "7oAAAAD0j1RIn9RCndQYPrRkQPSN058A9MxoP4Gn8KQYP7Gg+OcAYAAEiLDCSNQwGLvCTQAAAAvQUAAABEiUQkSEmJ0ESJVCQwQYnCg+8ERIlk"
    text .= "JFBBieyJfCQMQY15A4l8JCSLVCQkSIlMJChEiUwkTDlUJAwPjmgBAABIi0QkKIt8JDAx20SJVCQ0iRwkRTHJiXwkEEqNRAAMTIlEJDjrPA8fhA"
    text .= "AAAAAAQYP5BQ+PBgYAAIlUJBBFMcnHBCQAAAAAg8IBSIPABEU54Q+P2wAAAIt8JAw5+g+NzwAAAESLAESJ7kSJ/USJwUSJw0UPtsDB6RAPtv+L"
    text .= "HCQPtslBifpEifdBicspzkGD6x9ED0jeRInWRCnXge7oAAAAD0j3RInHRCnFg+9GD0j9QTnzRA9M3kGD+xpAD57Gg/MBQYnbQSHzg/8aQA+exk"
    text .= "Eh875qAAAAKc6D6WoPSM6+EwAAAEQp1kGD6hNED0jWvhsAAABEKcZBg+gbRA9IxkQ50UEPTMqD+Rh/CkGD+BgPjqoGAABFhNsPhRH///9Bg8EB"
    text .= "g8IBSIPABEU54Q+OJf///0SLVCQ0i0QkEEyLRCQ4RCnQjVABg/onfzVBg/xBD4SyBgAAi1QkJEG8QQAAADlUJAwPj5j+//+LRCQwiUQkEItEJB"
    text .= "BEKdCNUAGD+id+y41I2YlUJDBEi0wkTEyJwkSLZCRQRItEJEiJRCQogfnMAQAAD4dwBgAAi3wkWItMJFRBjVoCRIkUJEhj2yn5SIu8JMAAAABI"
    text .= "Y8lIAdlIjTSPRInHDx9AAESLDkSJ7UGJ+o1//0SJyUSJyEUPtsnB6RAPtsQPtslBicMpzYPpHw9IzUSJ9SnFQYHr6AAAAEiLRCQYRA9I3USJ/U"
    text .= "QpzUGD6UZED0jNSAHGRDnZQQ9My4P5Gn8KQYP5Gg+O6gYAAIsEJIu8JNgAAABIY0wkVEWJwYlEJAxIi7QkwAAAAEUp0Y1v/khjvCTIAAAASAHZ"
    text .= "TI0cjonoSMHnAkiJPCRDjQwKRInOOcF9XEGB+ccAAAAPj6wGAABBixtEie2J2Q+2/w+228HpEA+2ySnNg+kfD0jNRIn1Kf2B7+gAAAAPSP1Eif"
    text .= "0p3YPrRg9I3UiLLCRBg8EBSQHrOfkPTM+D+Rp/BYP7Gn6Zg8YBi3wkMItEJAxrzg5Ei0wkJDn5D4y3+v//jQx2OfkPj6z6//9BjVr8hdsPjp4G"
    text .= "AACLjCTIAAAARI1IBESJRCQMSIu8JMAAAABNY8mJRCQUD6/LSGPJTAHJSI08j0GNSsuJDCTraQ8fgAAAAABBuVQAAABBKcGD6FRBD0jBQbk9AA"
    text .= "AARSnBQYPoPUUPSMFBuSoAAABBKcmD6SpBD0jJRDnAQQ9MwIP4Cn8Jg/kKD46CAAAAiwQkOcMPhAgGAABIi0QkGEgBx4PrAQ+E9wUAAIsPQbug"
    text .= "AAAAvUoAAACJyA+29Q+2ycHoEEGJ8L50AAAAD7bAQYnBQSnDQYHpoAAAAEUPSMtFicNEKcZBg+t0RA9I3onOKc2D7koPSPVFOdlFD0zLQYP5EA"
    text .= "+PQf///4P+EA+POP///0SLRCQMi0QkFL4BAAAAi2wkXIXtfmpIY3wkMEyLnCToAAAAiTQkMdtIiflIaf9WVVVVwfkfSMHvICnPg8cJZi4PH4QA"
    text .= "AAAAAEWLSwhEidFEic5EKdZEKckPSM45z3wTQTlDBHwNi0wkEEE5Cw+OvwQAAIPDAUmDwxA563XLizQki3wkXDm8JPAAAAB+OkiLnCToAAAAjQ"
    text .= "y9AAAAAESLTCQQg8cBSGPJiXwkXIkEi0iNQQFIjQyFAAAAAESJDINEiVQLBIl0CwhEi0wkEEGDwQlFOcwPj8z4//8PH4AAAAAAg0QkIAKLVCRo"
    text .= "i0QkIIt8JFgBfCRUSIt8JGBIAXwkQDnQD4xh+P//TIuMJPgAAACLhCTgAAAAQccB6AMAAIPACoXAD47DAAAAOYQk2AAAAA+OtgAAAA+vhCTIAA"
    text .= "AAi5Qk0AAAAESNmnr///9Ii5QkwAAAAEiYSI0cgkljw4sMg0iNNIUAAAAAQYnID7bFD7bJQcHoEEGJwkUPtsBBOcBBD03AOcgPTME9zQAAAH5d"
    text .= "RTnQRInSQQ9O0DnKD0/RKdCD+Hh+R4t8MwxEicWJ+In6QA+2/8HoEA+21g+2wCnFRCnAD0jFRInVKdVEKdIPSNWJzSn9Kc8PSP050A9MwoP4Hn"
    text .= "8Jg/8eD446AgAAi0QkXEiDxHhbXl9dQVxBXUFeQV/DDx+EAAAAAACJ2IP7AXQNSIPrAUg53w+FKvn//0iLDCTpevn//w8fAMdEJBQAAAAARItA"
    text .= "BESJ7kSJ/USJwUSJw0UPtsDB6RAPtv8PtslBifpEifdBicspzkGD6x9ED0jeRInWRCnXge7oAAAAD0j3RInHRCnFg+9GD0j9QTnzRA9M3kGD+x"
    text .= "p/BYP/Gn5MQbtqAAAAQSnLg+lqQQ9Iy0G7EwAAAEUp00GD6hNFD0jTQbsbAAAARSnDQYPoG0UPSMNEOdFBD0zKg/kYD484+v//QYP4GA+PLvr/"
    text .= "/0SLQAhEie5Eif1EicFEicNFD7bAwekQD7b/D7bJQYn6RIn3QYnLKc5Bg+sfRA9I3kSJ1kQp14Hu6AAAAA9I90SJx0QpxYPvRg9I/UE580QPTN"
    text .= "5Bg/safwWD/xp+TEG7agAAAEEpy4PpakEPSMtBuxMAAABFKdNBg+oTRQ9I00G7GwAAAEUpw0GD6BtFD0jDRDnRQQ9MyoP5GA+Pj/n//0GD+BgP"
    text .= "j4X5//+LTCQURTHJvwEAAACJVCQQhckPRDwkiTwk6ZD4//8PH4QAAAAAAEGD+QV+KsdEJBQBAAAA6XX+//9Bg/v5D4Rk9///RY1LCunO9f//Zi"
    text .= "4PH4QAAAAAAIlUJBBFMcnHBCQBAAAA6UX4//8PH0QAAEyJwkSLTCRMRItEJEhEi2QkUEGDwQXpkfX//w8fRAAARInI6Yf3///HRCRcAAAAAOnq"
    text .= "/P//i4Qk0AAAAEiNdDMIRInbjXjfi278RYnEieiJ6kAPtu3B6BAPttYPtsBBKcREKcBBD0jERYnUQSnURCnSQQ9I1EGJzEEp7CnNQQ9I7DnQD0"
    text .= "zCg/gtfwWD/S1+eIsWRInFRYnUidDB6BAPtsApxUQpwA9IxQ+27g+20kEp7EQp1UEPSOxBicxBKdQpykEPSNQ56A9MxYP4LX8Fg/otfjWJ2EQp"
    text .= "2IPABmnA6AMAAD1iogEAD48P/f//SGPQwfgfSGnSKY2PTEjB+iUpwkGJEen0/P//kIPDAUiDxgQ5+w+FMP///+u6Dx+AAAAAAIP/AQ+Fp/j//4"
    text .= "sEJEG6AQAAAOkC+f//RItMJCTpa/T//40MnQAAAABIi7wk6AAAAEiLnCToAAAASGPJizQkTI0MjQQAAABMjRyPTAHLiwtBKws5TCQofhtBiQOL"
    text .= "RCQQiQNIi4Qk6AAAAEaJVAgEQol0CAhEi0wkEEGDwQTpC/T//0SLRCQMi0QkFDH26W36//8="
    MobCode := LoadCode(text)
}
/*
(* Finds mob HP bars. out: x1,x2,top,boss. hp: your own health in 1/1000 (1000 when the bar isn't shown). *)
static inline int near(unsigned c,int r,int g,int b,int t){int R=(int)(c>>16&255)-r,G=(int)(c>>8&255)-g,B=(int)(c&255)-b;
  if(R<0)R=-R;if(G<0)G=-G;if(B<0)B=-B;return R<=t&&G<=t&&B<=t;}
#define GRN(c) near(c,0x1f,0xe8,0x46,26)
#define RED(c) near(c,0x6a,0x13,0x1b,24)
__attribute__((ms_abi,section(".text.a"))) int mobs(const unsigned *px,int pitch,int W,int H,int off,int *out,int maxout,int *hp){
  int n=0;
  for(int y=100;y<H-130;y+=2){const unsigned *p=px+y*pitch;
    for(int x=275;x<W-45;x+=3){
      if(!GRN(p[x])||!GRN(p[x+1])||!GRN(p[x+2]))continue;
      int skip=0;for(int i=0;i<n;i++){int w=out[i*4+1]-out[i*4];if(x>=out[i*4]-6&&x<=out[i*4+1]+6&&y<out[i*4+2]+w/3+8&&y>=out[i*4+2]){skip=out[i*4+1]+7;break;}}
      if(skip){x=skip;continue;}
      int a=x,b=x+2;
      while(a>1&&x-a<4&&GRN(p[a-1]))a--;
      int w=0;
      for(int lim=5;lim<=65;lim+=60){               (* the HP text can cut the bar in two *)
        int red=0,gap=0,b2=x+2;
        for(int i=b2+1;i<W-4&&gap<=lim;i++){unsigned c=p[i];int g=GRN(c)&&!red,r=RED(c);
          if(g||r){if(gap>5&&!((GRN(p[i+1])||RED(p[i+1]))&&(GRN(p[i+2])||RED(p[i+2])))){gap++;continue;}b2=i;gap=0;if(r)red=1;}else gap++;}
        b=b2;w=b-a+1;if(w>=40)break;}
      if(w<40||w>500){x+=2;continue;}
      int top=y,q=a+2;while(top>1&&GRN(px[(top-1)*pitch+q]))top--;
      int bot=y;while(bot<H-2&&bot-top<200&&GRN(px[(bot+1)*pitch+q]))bot++;
      int h=bot-top+1;
      if(h*14<w||h*3>w)continue;
      int boss=0;
      for(int i=4;i<54&&top-i>0;i++){unsigned c=px[(top-i)*pitch+a+4];if(near(c,0xa0,0x74,0x4a,16)||near(c,0x54,0x3d,0x2a,10)){boss=1;break;}}
      int hit=-1;for(int i=0;i<n;i++){int d=top-out[i*4+2];if(d<0)d=-d;if(d<w/3+10&&a<=out[i*4+1]&&b>=out[i*4]){hit=i;break;}}
      if(hit>=0){if(w>out[hit*4+1]-out[hit*4]+1){out[hit*4]=a;out[hit*4+1]=b;out[hit*4+2]=top;out[hit*4+3]=boss;}x=b+1;continue;}
      if(n<maxout){out[n*4]=a;out[n*4+1]=b;out[n*4+2]=top;out[n*4+3]=boss;n++;}
      x=b+6;
    }}
  (* the health bar at the top right *)
  *hp=1000;int y=off+10,x0=W-134,x1=W-33;
  if(y>0&&y<H){const unsigned *p=px+y*pitch;unsigned c=p[x0];int R=c>>16&255,G=c>>8&255,B=c&255,hi=R>G?R:G,lo=R<G?R:G;if(B>hi)hi=B;if(B<lo)lo=B;
    if(hi>205&&hi-lo>120&&near(p[x0+3],R,G,B,30)){int e=x0;while(e<x1&&(near(p[e+1],R,G,B,45)||near(p[e+2],R,G,B,45)))e++;
      *hp=(e-x0+6)*1000/(x1-x0+6);if(*hp>1000)*hp=1000;}}
  return n;}
*/
