// Quest routes ported from Ants, Places and Givers. GPL-3.0.
// Credit to Natro Macro, noobyguy and dully176.
using System;
using System.Drawing;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Linq;

public partial class QuestEngine {
    class Trip {
        public string Name,Flags;
        public string[] Steps;
        public int Wait,Gate;
        public Trip(string name,string path,int wait,int gate,string flags){
            Name=name;Steps=path.Split(';');Wait=wait;Gate=gate;Flags=flags;
        }
    }
    static readonly Trip[] Trips={
        new Trip("Wealth Clock","sa 44.75;a 28;s 10;a 6;sa 12;wait 500;d 1.5;w 12.2;a 14;sd 1.5;s 15;a 7.5;wait 500;d 1.75;w 4;a 22.5;turn -2;w 40;s 1;d 20;w 5;a 16;w 15",60,0,""),
        new Trip("Honey Dispenser","",60,0,"club: true, slot: true, "),
        new Trip("Treat Dispenser","sa 67.5;turn 4;w 30;wd 20;turn 2;w 43.5;d 16;down w;wait 200;jump 100;wait 800;up w;turn -2;w 29.25;wa 17;w 3",60,0,"club: true, "),
        new Trip("Blueberry Dispenser","sa 88.875;a 27;wait 50;turn -2;w 30;wd 11.5;d 2",240,0,"club: true, "),
        new Trip("Strawberry Dispenser","sa 67.5;turn 4;w 31.5;a 9;s 9;a 58.5;w 49.5;a 20.25;turn 4;w 60.75;turn 2;s 9;sd 15.75;a 30;w 36;a 28;d 5;s 3.5;a 23.5;s 3;d 10;a 3;s 8",240,0,"club: true, "),
        new Trip("Coconut Dispenser","down d;jump 100;go 2;down w;go 1.8;up w;go 30;up d;jump 300;d 4;w 5;d 3;jump 300;w 6;wa 2;w 8;down w;down d;go 11;up d;jump 200;wait 1100;jump 200;go 4;up w;turn -1;w 30;wait 100;turn 1;a 15.7;w 8",240,0,""),
        new Trip("Royal Jelly Dispenser","cannon;fire;down a;wait 750;glide;wait 2250;down w;wait 1000;up a;wait 1000;up w;wait 2000;w 13",1320,0,"glider: true, "),
        new Trip("Blue Field Booster","sa 88.875;a 27;wait 50;turn -2;w 50;jump 100;w 6;d 5;sd 9;d 4;a 2;s 21;wa 3.4;a 16",45,0,""),
        new Trip("Red Field Booster","sa 67.5;turn 4;w 31.5;a 9;s 9;a 58.5;w 49.5;a 20.25;turn 4;w 60.75;turn 2;s 9;sd 15.75;a 29.7;w 11.25;a 13.5",45,0,""),
        new Trip("Field Booster","cannon;fire;wait 3000;d 40.5",45,0,""),
        new Trip("Black Bear","s 10;d 13.5;w 6;s 6",0,0,"giver hour: true, "),
        new Trip("Brown Bear","sa 44.75;a 42.5;s 8.5;a 22.5;turn -2;w 40;s 1.2;d 15",0,0,"giver hour: true, "),
        new Trip("Polar Bear","sa 67.5;turn 4;w 31.5;a 9;s 9;a 58.5;w 49.5;a 3.375;w 36;d 60;s 60;a 9;w 9;s 5;d 2",0,15,"giver "),
        new Trip("Honey Bee","sa 67.5;turn 4;w 31.5;a 9;s 9;a 58.5;w 49.5;sa 2.25;a 36;up wasd;turn -2;down w;jump 300;wait 500;turn 2;down w;wait 1000;jump 300;go 6;up w;d 6;w 7;a 6;d 3;w 32;s 8.5",0,15,"giver "),
        new Trip("Bucko Bee","sa 88.875;a 27;turn -2;w 50;up wasd;jump 100;w 6;d 5;sd 9;d 4;a 2;s 28;w 1.75;a 9.5;w 6.5;up wasd;wait 100;jump 300;w 5",0,0,"giver "),
        new Trip("Riley Bee","up wasd;jump 100;d 2;wd 1.8;d 32;up wasd;jump 300;d 2;wd 6;d 3;up wasd;turn 2;wait 100;down w;jump 300;up w;w 2;up wasd;wait 1000;down d;jump 100;wait 100;jump 100;wait 100;drop;up d;wait 1100;d 20;w 2;wd 12;w 10;s 6;up wasd;turn 2;wait 100;w 5;up wasd;wait 100;jump 300;w 6;up wasd;wait 300",0,0,"giver glider: true, "),
        new Trip("Ant Pass","w 3;a 52;w 3;down w;jump 300;down d;go 5;up d;jump 300;up w;wait 500;w 2;d 15;wd 6;w 7;sa 5;w 23;a 12;wa 8;w 10;d 5;wd 25;a 25;s 17",120,20,"slot"),
    };
    readonly Dictionary<string,DateTime> next=new Dictionary<string,DateTime>();
    public static string Prompt(Game io){return Hive.PromptText(io);}
    static bool SafePrompt(string text,string name,bool giver){
        string s=Regex.Replace(text,@"\s+"," ").Trim();
        string action=giver?"Talk to "+Regex.Escape(name):
            name=="Ant Pass"?@"(?:Get|Take|Claim) (?:a )?Free Ant Pass":
            @"(?:(?:Use|Activate|Claim|Check|Get|Collect) (?:the )?)?(?:Free )?"+Regex.Escape(name);
        return Has(s,@"^(?:\[?E\]?\s*[-:]?\s*)?"+action+@"[.!]?$");
    }
    static bool Confirm(Game io,Trip trip){
        for(int i=0;i<2;i++){
            io.Wait(240);
            string text=Prompt(io);
            if(!SafePrompt(text,trip.Name,trip.Flags.Contains("giver"))){
                io.Log("Unconfirmed prompt: "+text);
                return false;
            }
        }
        return true;
    }
    Trip Choose(List<Entry> quests,Game io){
        foreach(var trip in Trips.OrderBy(t=>t.Wait==0 ? 0:1).ThenByDescending(t=>t.Name.Length)){
            DateTime when;
            if(trip.Gate>bees || (trip.Flags.Contains("club")&&!Club) ||
                (trip.Flags.Contains("glider")&&io.Glider!="Glider") ||
                (trip.Name=="Honey Dispenser" && Hive.KnownSlot(io)==0) ||
                (next.TryGetValue(trip.Name,out when)&&when>DateTime.UtcNow))continue;
            foreach(var q in quests){
                if(trip.Flags.Contains("giver")){
                    if(q.Complete!=null && Has(q.Complete,@"^Complete\W+Talk to "+trip.Name+@"[.!]?$") &&
                        !Trips.Any(t=>t!=trip && t.Flags.Contains("giver") && Has(q.Title,t.Name)))return trip;
                }else if(q.Complete==null && q.Tasks.Any(s=>!Done(s) &&
                    (trip.Name=="Ant Pass"?Has(s,@"^Defeat\b.*\bAnts?\b"):
                     Has(s,@"^Use\b.*\b"+trip.Name+@"\b") &&
                     !(trip.Name=="Field Booster" && Has(s,@"\b(Red|Blue)\b")))))return trip;
            }
        }
        return null;
    }
    // Invoke only when New stuff is enabled, after PickField and Hive.Prepare.
    // True means the avatar left the hive. Do not start another route from here.
    public bool Extras(Game io,string title){
        if(!Hive.AtHive(io) || io.Pollen()!=0)return false;
        Trip trip;
        using(var bmp=io.Grab())trip=Choose(Selected(bmp,title,""),io);
        if(trip==null)return false;
        if(!Hive.AtHive(io)||io.Pollen()!=0)return false;
        try{
            io.Log("Going to "+trip.Name);
            string[] path=trip.Steps;
            io.RouteCam=0;
            if(trip.Name=="Honey Dispenser"){
                int slot=Hive.KnownSlot(io);
                if(slot<1 || slot>6)return false;
                io.RouteCam=io.Cam;
                io.Move("w",1);io.Move("a",9.2*(7-slot)+10);io.Move("sd",2);io.Move("s",2);
                io.Steer("");
            }else{
                if(path[0]=="cannon"){Hive.ToCannon(io);path=path.Skip(1).ToArray();}
                else if(trip.Name!="Ant Pass")Hive.ToRamp(io);
                Routes.Steps(io,path);
            }
            io.Release();io.Wait(500);
            if(!Confirm(io,trip)){
                Status="Stopped before interacting with "+trip.Name;
                io.Log(Status);return true;
            }
            io.Tap("e",100);
            if(trip.Flags.Contains("giver")){
                io.Wait(1800);
                bool talked=Talk(io);
                if(talked && Confirm(io,trip)){
                    io.Tap("e",100);io.Wait(1800);talked=Talk(io);
                }
                Status=talked?"Check the quest list for the next task.":"Check the conversation manually.";
            }else{
                next[trip.Name]=DateTime.UtcNow.AddMinutes(trip.Wait).AddSeconds(30);
                Status=trip.Name=="Ant Pass"?"Check the free pass. Start the challenge yourself.":"Check "+trip.Name+" and return to your hive.";
            }
            io.Log(Status);
            return true;
        }finally{io.Release();}
    }
    static int Edge(Bitmap frame){
        double scale=Scale();
        for(int y=frame.Height*2/3;y<frame.Height-20*scale;y++){
            bool ok=true;
            for(int i=0;i<18 && ok;i++){
                int dy=2+3*(i%6);
                int x=frame.Width/2+(int)((i/6-1)*40*scale);
                if(x<0 || x>=frame.Width){ok=false;break;}
                Color c=frame.GetPixel(x,y+(int)(dy*scale));
                Color expected=Color.FromArgb(dy<10?0x2257A8:0x3283FF);
                ok=Math.Abs(c.R-expected.R)<=12 && Math.Abs(c.G-expected.G)<=12 && Math.Abs(c.B-expected.B)<=12;
            }
            if(ok)return y;
        }
        return -1;
    }
    static bool Talk(Game io){
        for(int clicks=0;clicks<80;clicks++){
            int edge;
            using(var bmp=io.Grab()){
                edge=Edge(bmp);
                if(edge<0)return clicks>0;
                int width=Math.Min(bmp.Width,(int)(700*Scale())),top=bmp.Height*45/100;
                using(var crop=bmp.Clone(new Rectangle((bmp.Width-width)/2,top,width,bmp.Height-top),bmp.PixelFormat)){
                    string s=Text(crop);
                    if(s.Trim().Length<5 || Has(s,@"present|purchase|donat|gift|buy|pay|spend|cost|sell|trade|exchange|skip|abandon|accept|decline|ticket|robux|\b(yes|no|confirm|choose)\b"))return false;
                }
            }
            using(var fresh=io.Grab()){
                if(Edge(fresh)!=edge)return false;
                io.Click(fresh.Width/2,edge-(int)(15*Scale()));
            }
            io.Wait(300);
        }
        return false;
    }
    // Only a dedicated manual action after starting the challenge. Never use
    // inventory, consume an Ant Pass, or click an amulet choice.
    public static void FightAnts(Game io){
        io.Log("Ant Challenge. Choose Keep yourself at the end.");
        try{
            io.RouteCam=io.Cam;
            io.Move("s",9);io.Move("wd",3);io.Move("w",1);io.Steer("");
            var elapsed=System.Diagnostics.Stopwatch.StartNew();
            io.Collect();
            while(elapsed.Elapsed.TotalSeconds<315){
                io.Wait(1000);
                using(var bmp=io.Grab()){
                    int width=Math.Min(bmp.Width,(int)(500*Scale()));
                    using(var crop=bmp.Clone(new Rectangle((bmp.Width-width)/2,0,width,bmp.Height),bmp.PixelFormat)){
                        if(Has(Text(crop),@"\b(keep|replace|amulet)\b")){
                            io.Log("Check the amulet. Choose Keep.");break;
                        }
                    }
                }
            }
        }finally{io.Release();}
    }
}
