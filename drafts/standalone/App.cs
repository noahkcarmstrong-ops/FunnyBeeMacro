using System;
using System.IO;
using System.Drawing;
using System.Linq;
using System.Diagnostics;
using System.Windows.Forms;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using System.Collections.Generic;

sealed partial class Bee {
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr h,int id,uint mod,uint key);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr h,int id);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool SetWindowDisplayAffinity(IntPtr h,uint mode);
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h,out Rectangle rect);
    [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h,ref Point p);
    [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h,IntPtr dc,uint flags);
    readonly Overlay overlay=new Overlay();
    readonly TrayIcon tray=new TrayIcon();
    Game io;
    bool active,testing,hotkeys,loading,confirmedSprinklers;
    volatile bool chams;
    volatile string last="";
    readonly int[] ids={1,2,3,4,6,7,8};
    static bool OldMacro(){
        foreach(var p in Process.GetProcesses())using(p){
            if(!p.ProcessName.StartsWith("AutoHotkey",StringComparison.OrdinalIgnoreCase))continue;
            if(p.MainWindowTitle=="Funny Bee Macro" || p.MainWindowTitle.Contains("FunnyBeeMacro.ahk"))return true;
        }
        return false;
    }
    static Process Roblox(){
        var p=Process.GetProcessesByName("RobloxPlayerBeta").FirstOrDefault(x=>x.MainWindowHandle!=IntPtr.Zero);
        if(p==null)throw new InvalidOperationException("Open Bee Swarm Simulator first.");
        return p;
    }
    public Bee(bool smoke){
        testing=smoke; InitMenu(smoke);chams=cfg["Chams"]=="On";
        Shown+=delegate{
            if(testing){
                using(var img=new Bitmap(Width,Height)){DrawToBitmap(img,ClientRectangle);img.Save(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"menu.png"));}
                if(!zones.ContainsKey("test")||!zones.ContainsKey("Chams"))throw new Exception("Menu is incomplete");
                Choose("+Quest");if(NoQuest||VisibleRow("Field")||!VisibleRow("Extras"))throw new Exception("Quest menu");
                Choose("-Quest");Choose("+Goal");if(!VisibleRow("GoalAmount"))throw new Exception("Goal menu");
                BeginInvoke(new Action(Close));return;
            }
            tray.Start(this);
            if(!Bind())Notice("Close the AutoHotkey beta first. Press Start here once it is closed.");
        };
        FormClosing+=delegate{
            Stop();animationTimer.Stop();foreach(int id in ids)UnregisterHotKey(Handle,id);
            overlay.Dispose();tray.Dispose();
        };
    }
    bool Bind(){
        if(OldMacro())return false;
        if(hotkeys)return true;
        foreach(int id in ids)if(!RegisterHotKey(Handle,id,0x4000,(uint)(111+id))){
            foreach(int n in ids)UnregisterHotKey(Handle,n);return false;
        }
        return hotkeys=true;
    }
    void Notice(string text){
        if(testing||IsDisposed)return;
        tray.Notify(text);
    }
    void Toggle(){
        if(WindowState==FormWindowState.Minimized){WindowState=FormWindowState.Normal;Activate();}
        else WindowState=FormWindowState.Minimized;
    }
    protected override void WndProc(ref Message m){
        if(m.Msg==0x312){
            int id=m.WParam.ToInt32();
            if(id==3 || (id==2&&active))Stop();
            else if(id==4)Toggle();
            else if(id==6)Choose("Chams");
            else if(id==7 || id==8)Snapshot(id==7);
            else BeginRun(id==2?"here":"start");
            return;
        }
        base.WndProc(ref m);
    }
    static Bitmap ClientImage(){
        using(var p=Roblox()){
            Rectangle r;IntPtr h=p.MainWindowHandle;
            if(!GetClientRect(h,out r)||r.Width<640||r.Height<400)throw new Exception("Restore Roblox first.");
            var bmp=new Bitmap(r.Width,r.Height);
            using(var g=Graphics.FromImage(bmp)){
                var dc=g.GetHdc();bool ok;
                try{ok=PrintWindow(h,dc,3);}finally{g.ReleaseHdc(dc);}
                if(!ok){bmp.Dispose();throw new Exception("Could not capture Roblox.");}
            }
            return bmp;
        }
    }
    void Snapshot(bool bar){
        try{using(var b=ClientImage()){
            if(bar){
                var tr=new Tracker(allFields[0]);tr.Scan(b,0,28);
                Notice(tr.Percent<0?"Could not see the pollen bar.":"Pollen bar "+tr.Percent+"%");
            }else{
                string file=Path.Combine(dataDir,"snapshot-"+DateTime.Now.ToString("yyyyMMdd-HHmmss")+".png");
                b.Save(file);Notice("Saved "+file);
            }
        }}catch(Exception e){Notice(e.Message);}
    }
    async void LoadTitles(){
        if(testing || loading || active)return;
        loading=true;
        try{
            var names=await Task.Run(()=>{using(var b=ClientImage())return new QuestEngine().ReadTitles(b);});
            options["Quest"]=new[]{"Off","All of them","Fastest one"}.Concat(names).Distinct().ToArray();
            if(names.Length==0)Notice("Open the quest list in Roblox to see quest names.");
        }catch(Exception ex){Notice(ex.Message);}finally{loading=false;}
    }
    void Log(string text){
        last=text;
        try{File.AppendAllText(Path.Combine(dataDir,"run.log"),DateTime.Now.ToString("s")+" "+text+Environment.NewLine);}catch(IOException){}
    }
    void Stop(){if(io!=null)io.Cancel();}
    async void BeginRun(string action){
        if(active||testing)return;
        FinishEdit();
        if(!Bind()){Notice("Close the beta or other app using F1–F8 first.");return;}
        try{
            using(var p=Roblox()){
                if(action=="claim" && MessageBox.Show(this,"Only continue if you have NO hive in this server. Have you confirmed this?","Claim a hive",MessageBoxButtons.YesNo,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.Yes)return;
                if(action=="ants" && MessageBox.Show(this,"Have you already started the Ant Challenge?","Ant Challenge",MessageBoxButtons.YesNo,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.Yes)return;
                if((action=="start"||action=="here") && cfg["Sprinkler"]!="None" && !confirmedSprinklers){
                    confirmedSprinklers=MessageBox.Show(this,"Is your reusable sprinkler in slot "+cfg["SprinklerKey"]+"? Choose No to skip sprinklers.","Check hotbar",MessageBoxButtons.YesNo,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)==DialogResult.Yes;
                }
                var copy=new Dictionary<string,string>(cfg);
                if(!confirmedSprinklers)copy["Sprinkler"]="None";
                double speed;if(!double.TryParse(copy["Speed"],System.Globalization.NumberStyles.Float,System.Globalization.CultureInfo.InvariantCulture,out speed)||speed<10||speed>150)speed=28;
                io=new Game(p,speed,copy["Glider"],copy["down"]=="lookup",double.Parse(copy["MaxHours"]),Log);
                active=true;WindowState=FormWindowState.Minimized;
                SetForegroundWindow(p.MainWindowHandle);
                await Task.Delay(230);
                Log("Start "+action);
                var run=new RunSession(io,copy,allFields,PublishFrame);
                await Task.Run(()=>run.Run(action));
                if(run.Proven!=null){
                    cfg["Field"]=run.Proven.Name;cfg["bees"]=Math.Max(int.Parse(cfg["bees"]),run.Proven.Bees).ToString();Save();
                }
                Log("Finished");
            }
        }catch(OperationCanceledException){Log("Stopped");}
        catch(Exception ex){Log(ex.Message);}
        finally{
            if(io!=null)io.Release();io=null;active=false;
            if(!IsDisposed){overlay.Hide();WindowState=FormWindowState.Normal;Notice(last);}
        }
    }
    void PublishFrame(Tracker t,Rectangle[] mobs,long now,int bags){
        if(IsDisposed||Disposing)return;
        Invoke((Action)delegate{
            if(!active||io==null)return;
            if(t==null){overlay.Hide();return;}
            overlay.Data=t;overlay.Now=now;overlay.Mobs=mobs;overlay.ShowBoxes=chams;
            overlay.HudCorner=cfg["HudCorner"];overlay.Bags=bags;
            if(!overlay.Visible){
                overlay.Bounds=io.Bounds;overlay.Show();
                if(!SetWindowDisplayAffinity(overlay.Handle,17)){overlay.Hide();throw new Exception("Unable to exclude overlay from screenshots.");}
            }
            overlay.Refresh();
        });
    }
    sealed class TrayIcon:IDisposable {
        readonly NotifyIcon icon=new NotifyIcon();
        public void Start(Bee app){
            icon.Icon=app.Icon;icon.Text="Funny Bee Macro - Standalone";
            icon.DoubleClick+=delegate{app.Toggle();};
            var m=new ContextMenuStrip();
            m.Items.Add("Show / hide   F4",null,delegate{app.Toggle();});
            m.Items.Add("Stop   F3",null,delegate{app.Stop();});
            m.Items.Add("Claim an unclaimed hive",null,delegate{app.BeginRun("claim");});
            m.Items.Add("Fight in active Ant Challenge",null,delegate{app.BeginRun("ants");});
            m.Items.Add("Open logs",null,delegate{Process.Start("explorer.exe","\""+app.dataDir+"\"");});
            m.Items.Add("Exit",null,delegate{app.Close();});
            icon.ContextMenuStrip=m;icon.Visible=true;
        }
        public void Notify(string text){icon.ShowBalloonTip(4000,"Funny Bee Macro",text,ToolTipIcon.Info);}
        public void Dispose(){icon.Visible=false;icon.Dispose();}
    }
}
