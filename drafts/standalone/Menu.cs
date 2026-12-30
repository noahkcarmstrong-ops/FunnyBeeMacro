// GPL-3.0. Windows Forms port of the custom GDI+ menu in lib/Menu.ahk.
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using System.Collections.Generic;
using System.Linq;
using System.IO;
using System.Diagnostics;
using System.Runtime.InteropServices;

sealed partial class Bee {
    readonly string[] order={"Quest","Field","Pattern","Travel","Glider","Goal","GoalAmount","Sprinkler","SprinklerKey","MaxHours","Extras","Chams","HudCorner"};
    readonly string[] labels={"Quest","Field","Pattern","Travel","Glider","Goal","Goal number","Sprinkler","Sprinkler key","Stop after","New stuff","Chams  F6","Info box"};
    readonly Dictionary<string,string[]> options=new Dictionary<string,string[]>{
        {"Quest",new[]{"Off","All of them","Fastest one"}},{"Field",Field.All().Select(x=>x.Name).ToArray()},
        {"Pattern",new[]{"Figure 8","Sweep"}},{"Travel",new[]{"Smart","Walk only"}},{"Glider",new[]{"Glider","Parachute","None"}},
        {"Goal",new[]{"Until I press Stop","Honey","Minutes","Bags"}},
        {"Sprinkler",new[]{"Basic (1)","Silver (2)","Golden (3)","Diamond (4)","Supreme (1)","None"}},
        {"Extras",new[]{"Off","On"}},{"Chams",new[]{"Off","On"}},
        {"HudCorner",new[]{"Bottom left","Bottom right","Top left","Top right"}}};
    readonly Dictionary<string,string> cfg=new Dictionary<string,string>();
    readonly Stopwatch animation=Stopwatch.StartNew();
    readonly Dictionary<string,RectangleF> zones=new Dictionary<string,RectangleF>();
    string hover="",press="",edit="",typed="",sliding="";
    long slideAt;
    int slideDir;
    float scale=1;
    readonly string dataDir=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"FunnyBeeStandalone");
    readonly Timer animationTimer=new Timer{Interval=25};
    readonly List<Field> allFields=Field.All();
    string SettingsFile {get{return Path.Combine(dataDir,"settings.txt");}}
    bool NoQuest{get{return cfg["Quest"]=="Off";}}
    static Color C(int rgb,int alpha=255){return Color.FromArgb(alpha,(rgb>>16)&255,(rgb>>8)&255,rgb&255);}
    static GraphicsPath Round(float x,float y,float w,float h,float r){
        var p=new GraphicsPath();float d=Math.Min(Math.Min(w,h),2*r);
        p.AddArc(x,y,d,d,180,90);p.AddArc(x+w-d,y,d,d,270,90);
        p.AddArc(x+w-d,y+h-d,d,d,0,90);p.AddArc(x,y+h-d,d,d,90,90);p.CloseFigure();return p;
    }
    static void Box(Graphics g,int rgb,float x,float y,float w,float h,float r,int alpha=255){
        using(var brush=new SolidBrush(C(rgb,alpha)))using(var path=Round(x,y,w,h,r))g.FillPath(brush,path);
    }
    static void Poly(Graphics g,int rgb,params PointF[] pts){using(var b=new SolidBrush(C(rgb)))g.FillPolygon(b,pts);}
    static void Caption(Graphics g,string text,float x,float y,float w,float h,int px,int rgb,bool left=false){
        using(var style=new StringFormat(StringFormatFlags.NoWrap){Alignment=left?StringAlignment.Near:StringAlignment.Center,LineAlignment=StringAlignment.Center})
        using(var b=new SolidBrush(C(rgb)))using(var f=new Font("Bahnschrift",px,FontStyle.Regular,GraphicsUnit.Pixel))
            g.DrawString(text,f,b,new RectangleF(x,y,w,h),style);
    }
    bool VisibleRow(string k){
        if(k=="Extras")return !NoQuest;
        if(k=="GoalAmount")return NoQuest && cfg["Goal"]!=options["Goal"][0];
        return NoQuest || !(new[]{"Field","Pattern","Travel","Goal"}.Contains(k));
    }
    void ResizeMenu(){
        int h=64+36*order.Count(VisibleRow)+8+54+(NoQuest?84:0)+66;
        ClientSize=new Size((int)Math.Round(360*scale),(int)Math.Round(h*scale));
        using(var path=Round(0,0,Width,Height,12*scale)){var old=Region;Region=new Region(path);if(old!=null)old.Dispose();}
        Invalidate();
    }
    void InitMenu(bool smoke){
        Text="Funny Bee Macro";Icon=new Icon(Field.Resource("bee"));
        AutoScaleMode=AutoScaleMode.None;FormBorderStyle=FormBorderStyle.None;TopMost=true;
        StartPosition=FormStartPosition.CenterScreen;DoubleBuffered=true;KeyPreview=true;BackColor=C(0xEFDC4A);
        using(var g=CreateGraphics())scale=smoke?1:Math.Min(g.DpiX/96f,Screen.PrimaryScreen.WorkingArea.Height/720f);
        foreach(var p in options)cfg[p.Key]=p.Value[0];
        cfg["Field"]="Strawberry";cfg["Sprinkler"]="Silver (2)";cfg["SprinklerKey"]="1";
        cfg["GoalAmount"]="10";cfg["MaxHours"]="8";cfg["Speed"]="28";cfg["down"]="lookdown";cfg["bees"]="5";
        if(!smoke){
            Directory.CreateDirectory(dataDir);
            var beta=Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"../../settings.ini"));
            if(!File.Exists(beta))beta=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"FunnyBeeMacro","settings.ini");
            var file=File.Exists(SettingsFile)?SettingsFile:beta;
            if(File.Exists(file))foreach(string line in File.ReadAllLines(file)){
                int i=line.IndexOf('=');if(i<1)continue;
                string k=line.Substring(0,i),v=line.Substring(i+1);
                if(cfg.ContainsKey(k) && (!options.ContainsKey(k)||options[k].Contains(v)||k=="Quest"))cfg[k]=v;
            }
            cfg["Goal"]=options["Goal"][0];
        }
        ResizeMenu();
        animationTimer.Tick+=delegate{if(Visible && WindowState!=FormWindowState.Minimized)Invalidate();};
        animationTimer.Start();
    }
    void Save(){if(!testing)File.WriteAllLines(SettingsFile,cfg.Select(p=>p.Key+"="+p.Value));}
    void Btn(Graphics g,string id,string text,float x,float y,float w,float h,float r,int face=0xFF9D14,int lip=0xB07515,int ink=0x3B2300,int arrow=0){
        zones[id]=new RectangleF(x,y,w,h+4);
        bool hot=hover==id,down=press==id && hot;
        float grow=down?-1:hot?1.4f:0;
        x-=grow;w+=2*grow;
        Box(g,0x5A4306,x+1,y+6,w-2,h+1,r,46);Box(g,lip,x,y+4,w,h,r);
        y+=down?3:hot?-2:0;
        Box(g,face,x,y,w,h,r);Box(g,0xFFFFFF,x+4,y+2,w-8,h*.36f,r*.6f,hot?72:38);
        if(hot)Box(g,0xFFFFFF,x,y,w,h,r,down?12:42);
        if(arrow!=0){
            float cx=x+w/2+(hot?2*arrow:0),cy=y+h/2,z=hot?6:5;
            Poly(g,ink,new PointF(cx-arrow*z*.7f,cy-z),new PointF(cx+arrow*z*.9f,cy),new PointF(cx-arrow*z*.7f,cy+z));
        }else Caption(g,text,x,y,w,h,h==38?19:h==28?20:15,ink);
    }
    void Mascot(Graphics g,double x,double y,double t,double turn,double size){
        double ca=Math.Cos(turn),sa=Math.Sin(turn),flap=.35+.5*Math.Sin(t*(active?55:38));
        Func<double,double,double,PointF> p=(a,b,c)=>new PointF((float)(x+(a*ca+c*sa)*size),(float)(y+(b+(c*ca-a*sa)*.42)*size));
        int side=sa>0?-1:1;
        Action<int> wing=d=>{
            Poly(g,0xffffff,p(d*.25,-1,.45),p(d*1.75,-1.3-flap,.35),p(d*1.75,-1.3-flap,-.65),p(d*.25,-1,-.35));
            Poly(g,0xbfe6f5,p(d*.7,-1.1-flap*.3,.25),p(d*1.5,-1.23-flap*.84,.2),p(d*1.5,-1.23-flap*.84,-.45),p(d*.7,-1.1-flap*.3,-.3));};
        wing(-side);
        Poly(g,0xE09A10,p(side,-1,-1),p(side,-1,1),p(side,1,1),p(side,1,-1));
        Poly(g,0xFFD84A,p(-1,-1,-1),p(1,-1,-1),p(1,-1,1),p(-1,-1,1));
        foreach(double a in new[]{-.75,.05}){
            Poly(g,0x1b2024,p(side,-1,a),p(side,-1,a+.45),p(side,1,a+.45),p(side,1,a));
            Poly(g,0x30363b,p(-1,-1,a),p(1,-1,a),p(1,-1,a+.45),p(-1,-1,a+.45));}
        Poly(g,0xffc21a,p(-1,-1,1),p(1,-1,1),p(1,1,1),p(-1,1,1));
        foreach(int i in new[]{-1,1}){
            double a=.45*i,b=t%3.7<.12?.03:.3;
            Poly(g,0x1b2024,p(a-.17,.02-b,1),p(a+.17,.02-b,1),p(a+.17,.02+b,1),p(a-.17,.02+b,1));
            if(b>.1)Poly(g,0xffffff,p(a-.08,-.2,1),p(a+.12,-.2,1),p(a+.12,.02,1),p(a-.08,.02,1));
            a=.72*i;Poly(g,0xff8f6b,p(a-.15,.4,1),p(a+.15,.4,1),p(a+.15,.58,1),p(a-.15,.58,1));}
        Poly(g,0x1b2024,p(-.24,.42,1),p(-.1,.42,1),p(-.06,.54,1),p(.06,.54,1),p(.1,.42,1),p(.24,.42,1),p(.13,.7,1),p(-.13,.7,1));
        wing(side);
    }
    protected override void OnPaint(PaintEventArgs e){
        if(!cfg.ContainsKey("Goal"))return;
        var g=e.Graphics;g.ScaleTransform(scale,scale);
        g.SmoothingMode=SmoothingMode.AntiAlias;g.TextRenderingHint=System.Drawing.Text.TextRenderingHint.AntiAliasGridFit;
        zones.Clear();double t=animation.Elapsed.TotalSeconds;
        using(var b=new SolidBrush(C(0xfff27a,38)))for(int x=10;x<500;x+=110)
            g.FillPolygon(b,new[]{new Point(x,0),new Point(x+46,0),new Point(x-90,640),new Point(x-136,640)});
        for(int j=4;j>=0;j-=4){
            var pts=new List<PointF>{PointF.Empty};
            for(int x=0;x<=360;x+=12)pts.Add(new PointF(x,(float)(51+j+2.4*Math.Sin(x/26.0+t*1.5)+1.6*Math.Sin(x/13.0-t*1.1))));
            pts.Add(new PointF(360,0));Poly(g,j==4?0xe9a414:0xfff048,pts.ToArray());
        }
        for(int i=1;i<=4;i++)Box(g,0xffffff,(float)(14+i*74+6*Math.Sin(t+i)),(float)(11+4*Math.Sin(t*1.3+i*2)),9+i,7,4,60);
        Caption(g,"Funny Bee Macro",54,3,216,46,21,0x1f2a30,true);
        Btn(g,"min","–",274,9,34,28,11);Btn(g,"close","×",314,9,34,28,11,0xfc4b3c,0xa92e24);
        Mascot(g,25+9*Math.Sin(t*1.5),27+5*Math.Sin(t*3),t,.85*Math.Cos(t*1.5),8);
        if(t%11<4.2){
            double a=t%11/4.2,x=-20+400*a;
            for(int i=1;i<=6;i++)Box(g,0x8a6a10,(float)(x-12-i*9),(float)(43+5*Math.Sin(a*14-i*.5)),3,3,1,120-i*18);
            Mascot(g,x,42+5*Math.Sin(a*14),t,.95,5);
        }
        int y=64;
        for(int i=0;i<order.Length;i++){
            string k=order[i];if(!VisibleRow(k))continue;
            bool list=options.ContainsKey(k),hot=hover.TrimStart('+','-')==k;
            if(hot)Box(g,0xfffbc8,8,y-3,344,34,14,105);
            Caption(g,labels[i],hot?21:18,y,110,28,15,0x1f2a30,true);
            int x=list?162:128,w=list?146:k=="GoalAmount" && cfg["Goal"]=="Honey"?132:92;
            zones[k]=new RectangleF(x,y,w,28);
            if(edit==k)Box(g,0xff9d14,x-3,y-3,w+6,34,14);
            Box(g,hover==k?0xdccb4c:0xcdbb36,x,y,w,28,11);Box(g,0xffffff,x+4,y+2,w-8,9,5,34);
            string v=edit==k?typed+(t%.9<.45?"|":""):cfg[k];
            if(v.Length>19)v=v.Substring(0,18)+"..";
            var clip=g.Save();g.SetClip(new Rectangle(x,y,w,28));
            float slide=sliding==k?(float)Math.Max(0,1-(animation.ElapsedMilliseconds-slideAt)/170.0):0;
            Caption(g,v,x+slideDir*slide*slide*w,y,w,28,15,0x1f2a30);g.Restore(clip);
            if(list){
                Btn(g,"-"+k,"",126,y,31,25,10,arrow:-1);
                Btn(g,"+"+k,"",313,y,31,25,10,arrow:1);
            }else Caption(g,k=="SprinklerKey"?"hotbar slot":k=="MaxHours"?"hours":cfg["Goal"].ToLowerInvariant(),138+w,y,206-w,28,13,0x7a6b12,true);
            y+=36;
        }
        y+=8;
        if(!active)Box(g,0xcfff6a,11,y-5,168,52,18,(int)(35+35*Math.Sin(t*2.6)));
        Btn(g,"start","Start  F1",16,y,158,38,16,0x7bdd25,0x4e9414,0x0f3300);
        Btn(g,"stop","Stop  F3",186,y,158,38,16,0xe8503c,0x97291b,0x3a0e0a);
        if(NoQuest){
            Btn(g,"here","Farm this zone  F2",16,y+54,190,30,13);
            Btn(g,"go","Go to field",216,y+54,128,30,13);
            Btn(g,"test","Test every field (about 30 min)",16,y+96,328,30,13);
        }else y-=84;
        var field=allFields.First(f=>f.Name==cfg["Field"]);
        string note=!NoQuest?"It picks the best fields for your quests":field.Name+(field.Bees>0?" needs "+field.Bees+" bees":" is open to everyone");
        Caption(g,note,16,y+136,328,18,12,0x6b5e10);
        Caption(g,"Speed "+cfg["Speed"]+"   -   version 0.36 preview",16,y+154,328,18,12,0x8a7a1c);
    }
    string Hit(Point p){return zones.FirstOrDefault(z=>z.Value.Contains(p.X/scale,p.Y/scale)).Key??"";}
    protected override void OnMouseMove(MouseEventArgs e){hover=Hit(e.Location);Cursor=hover==""?Cursors.Default:Cursors.Hand;}
    protected override void OnMouseLeave(EventArgs e){hover="";}
    [DllImport("user32.dll")]static extern bool ReleaseCapture();
    [DllImport("user32.dll")]static extern IntPtr SendMessage(IntPtr hwnd,int msg,IntPtr wp,IntPtr lp);
    protected override void OnMouseDown(MouseEventArgs e){
        FinishEdit();press=Hit(e.Location);
        if(press=="" && e.Y<60*scale){ReleaseCapture();SendMessage(Handle,0xa1,(IntPtr)2,IntPtr.Zero);}
        Invalidate();
    }
    protected override void OnMouseUp(MouseEventArgs e){
        var id=press;press="";
        if(id!=""&&Hit(e.Location)==id)Choose(id);
    }
    void Choose(string id){
        switch(id){
            case "close":Close();return;
            case "min":WindowState=FormWindowState.Minimized;return;
            case "stop":Stop();return;
            case "start":case "here":case "go":case "test":BeginRun(id);return;
        }
        string k=id.TrimStart('+','-');
        if(!options.ContainsKey(k)){edit=k;typed="";return;}
        if(k=="Quest")LoadTitles();
        var a=options[k];int dir=id.StartsWith("-")?-1:1;
        cfg[k]=a[(Math.Max(0,Array.IndexOf(a,cfg[k]))+dir+a.Length)%a.Length];
        if(!NoQuest)cfg["Goal"]=options["Goal"][0];
        sliding=k;slideAt=animation.ElapsedMilliseconds;slideDir=dir;
        Save();ResizeMenu();
    }
    void FinishEdit(){
        if(edit=="")return;
        long n;if(long.TryParse(typed,out n) && n>0 && (edit!="MaxHours"||n<=720) && (edit!="SprinklerKey"||n<=9))cfg[edit]=n.ToString();
        edit="";Save();
    }
    protected override void OnKeyPress(KeyPressEventArgs e){
        if(edit=="")return;
        if(e.KeyChar=='\b' && typed.Length>0)typed=typed.Substring(0,typed.Length-1);
        else if(char.IsDigit(e.KeyChar) && typed.Length<15)typed+=e.KeyChar;
        else if(e.KeyChar==27)edit="";
        else if(e.KeyChar==13)FinishEdit();
    }
}
