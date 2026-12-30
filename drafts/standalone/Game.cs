// GPL-3.0. Worker-side Windows input and the camera-relative travel rules.
using System;
using System.IO;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

public sealed class Game {
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h,out Rectangle r);
    [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h,ref Point p);
    [DllImport("user32.dll")] static extern void keybd_event(byte k,byte scan,uint flags,UIntPtr extra);
    [DllImport("user32.dll")] static extern void mouse_event(uint flags,uint x,uint y,int data,UIntPtr extra);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll")] static extern uint MapVirtualKey(uint key,uint mode);
    readonly IntPtr handle;
    readonly HashSet<byte> keys=new HashSet<byte>();
    readonly object gate=new object();
    readonly Action<string> report;
    readonly double basic;
    readonly bool reverse;
    readonly long limit;
    volatile bool cancelled;
    bool mouse;
    public string SessionID {get;private set;}
    public string Glider {get;private set;}
    public int Cam {get;set;}
    public int RouteCam {get;set;}
    public double Speed {get;private set;}
    public Rectangle Bounds {get;private set;}
    public readonly Stopwatch Clock=Stopwatch.StartNew();
    public Game(Process process,double speed,string glider,bool reversed,double hours,Action<string> logger){
        handle=process.MainWindowHandle;
        SessionID=process.Id+"-"+process.StartTime.Ticks+"-"+handle;
        basic=Speed=speed;Glider=glider;reverse=reversed;report=logger;limit=(long)(hours*3600000);
        Bounds=Rect();
    }
    Rectangle Rect(){
        Rectangle r;Point pt=Point.Empty;
        if(!GetClientRect(handle,out r)||!ClientToScreen(handle,ref pt)||r.Width<640||r.Height<400||r.Width>7680||r.Height>4320)
            throw new InvalidOperationException("Check the Roblox window.");
        r.Location=pt;return r;
    }
    public void Guard(){
        if(cancelled || (GetAsyncKeyState(114)&0x8000)!=0)throw new OperationCanceledException();
        if(Clock.ElapsedMilliseconds>=limit)throw new InvalidOperationException("Time limit reached");
        if(GetForegroundWindow()!=handle || Rect()!=Bounds || (GetAsyncKeyState(27)&0x8000)!=0){
            Release();throw new InvalidOperationException("Roblox lost focus or moved. Input released.");
        }
    }
    public void Log(string text){report(text);}
    public void Wait(int ms){
        long until=Clock.ElapsedMilliseconds+ms;
        for(;;){Guard();long left=until-Clock.ElapsedMilliseconds;if(left<=0)return;Thread.Sleep((int)Math.Min(12,left));}
    }
    static byte Code(string key){
        switch(key.ToLowerInvariant()){
            case "space":return 32;case "period":case ".":return 190;case "comma":case ",":return 188;
            case "lookup":case "pgup":return 33;case "lookdown":case "pgdn":return 34;
            case "zoomout":return 79;case "zoomin":return 73;
        }
        if(key.Length==1 && "wasde1234567890".Contains(key.ToLowerInvariant()))return (byte)char.ToUpperInvariant(key[0]);
        throw new InvalidOperationException("Unknown control "+key);
    }
    static void Send(byte k,bool release){
        keybd_event(k,(byte)MapVirtualKey(k,0),(release?2u:0u)|((k==33||k==34)?1u:0u),UIntPtr.Zero);
    }
    public void Down(string key){
        lock(gate){
            Guard();byte k=Code(key);
            if(keys.Add(k))Send(k,false);
        }
    }
    public void Up(string key){lock(gate){byte k=Code(key);if(keys.Remove(k))Send(k,true);}}
    public void Tap(string key,int ms=50){Down(key);try{Wait(ms);}finally{Up(key);}}
    public void Release(){
        lock(gate){
            foreach(byte k in keys)Send(k,true);
            keys.Clear();Drop();
        }
    }
    public void Cancel(){cancelled=true;Release();}
    public void Drop(){lock(gate){if(mouse)mouse_event(4,0,0,0,UIntPtr.Zero);mouse=false;}}
    public void Collect(){
        lock(gate){
            Guard();if(mouse)return;
            if((GetAsyncKeyState(1)&0x8000)!=0)throw new InvalidOperationException("Let go of the mouse first.");
            Cursor.Position=new Point(Bounds.Left+Bounds.Width/2,Bounds.Top+Bounds.Height/2);
            Guard();mouse=true;mouse_event(2,0,0,0,UIntPtr.Zero);
        }
    }
    public void Click(int x,int y){
        Guard();Drop();
        Point p=new Point(Bounds.Left+x,Bounds.Top+y);
        if(!Bounds.Contains(p))throw new InvalidOperationException("Click outside Roblox");
        Cursor.Position=p;Wait(45);
        lock(gate){
            Guard();if(Cursor.Position!=p)throw new InvalidOperationException("Mouse moved");
            mouse_event(2,0,0,0,UIntPtr.Zero);mouse_event(4,0,0,0,UIntPtr.Zero);
        }
    }
    public void Scroll(int notches){
        Guard();if(!Bounds.Contains(Cursor.Position))throw new InvalidOperationException("Move the mouse over Roblox");
        mouse_event(2048,0,0,120*notches,UIntPtr.Zero);
    }
    public void Capture(Bitmap bmp){
        Guard();using(var g=Graphics.FromImage(bmp))g.CopyFromScreen(Bounds.Location,Point.Empty,bmp.Size);
    }
    public Bitmap Grab(){
        var b=new Bitmap(Bounds.Width,Bounds.Height,PixelFormat.Format32bppArgb);
        try{Capture(b);return b;}catch{b.Dispose();throw;}
    }
    unsafe double ReadBar(){
        using(var b=new Bitmap(Bounds.Width,Math.Min(240,Bounds.Height),PixelFormat.Format32bppArgb)){
            Capture(b);
            var d=b.LockBits(new Rectangle(Point.Empty,b.Size),ImageLockMode.ReadOnly,b.PixelFormat);
            try{
                uint* p=(uint*)d.Scan0;
                double bag=Bag.Read(p,d.Stride/4,b.Width,b.Height);
                Speed=Boost.Read(p,d.Stride/4,b.Width,b.Height,basic);
                return bag;
            }finally{b.UnlockBits(d);}
        }
    }
    public double Pollen(){return ReadBar();}
    static readonly string[] Directions={"w","wd","d","sd","s","sa","a","wa"};
    public void Steer(string dir){
        dir=dir.ToLowerInvariant();
        if(dir.Length>1 && Array.IndexOf(Directions,dir)<0)dir=""+dir[1]+dir[0];
        int n=Array.IndexOf(Directions,dir);
        if(dir!="" && n<0)throw new InvalidOperationException("Unknown direction "+dir);
        string real=n<0?"":Directions[((n+RouteCam-Cam)%8+8)%8];
        foreach(char k in "wasd")if(!real.Contains(k.ToString()))Up(k.ToString());
        foreach(char k in real)Down(k.ToString());
    }
    public void Walk(double tiles){
        double prev=Clock.Elapsed.TotalSeconds,dist=0;
        while(dist<tiles){
            Guard();ReadBar();
            if(!(Speed>0 && Speed<450))throw new InvalidOperationException("Movement speed unavailable");
            double now=Clock.Elapsed.TotalSeconds;
            if(now-prev>.4)throw new InvalidOperationException("Movement interrupted");
            dist+=(now-prev)*Speed/4;prev=now;
            if(dist<tiles)Thread.Sleep(3);
        }
    }
    public void Move(string keys,double tiles){Steer(keys);Walk(tiles);}
    public void Turn(int clicks){
        for(int i=0;i<Math.Abs(clicks);i++){Tap(clicks>0?"period":"comma",55);Wait(45);Cam=(Cam+Math.Sign(clicks)+8)%8;}
    }
    public void Tilt(int angle){
        for(int i=0;i<11;i++){Tap(reverse?"lookup":"lookdown",25);Wait(20);}
        for(int i=0;i<(int)Math.Round((80-angle)/15.0);i++){Tap(reverse?"lookdown":"lookup",25);Wait(20);}
    }
    public void Zoom(bool outward){for(int i=0;i<5;i++){Tap(outward?"zoomout":"zoomin",35);Wait(35);}}
}
