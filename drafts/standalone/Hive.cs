// Funny Bee Macro (GPL-3.0). Map distances and camera logic from the AHK
// macro and its Natro Macro routes. No reset, purchase or inventory actions.
using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Text.RegularExpressions;

public static class Hive
{
    const double Gap = 9.2;
    static string owner;
    static int slot;
    static readonly int[] Gold = {0xd28f0c,0xc08200,0x916507,0x845c00,0xb97e03,0xaa7400,0xffb325,0x694a00,0xa28645};

    static void Remember(Game io, int number)
    {
        if (owner!=io.SessionID || number!=0) slot=number;
        owner=io.SessionID;
    }

    public static int KnownSlot(Game io)
    {
        return owner==io.SessionID ? slot : 0;
    }

    static bool High(double value) { return value>=95 && value<=100; }

    public static bool ReadyToSell(Game io)
    {
        if (!High(io.Pollen())) return false;
        io.Wait(150);
        return High(io.Pollen());
    }

    // Sample in real client pixels, scaling the AHK virtual 400x50 prompt
    // area using the measured pollen bar. A blue box alone never authorizes E.
    static bool Blue(Bitmap frame)
    {
        if (Bag.Span<=0) return false;
        double scale=Bag.Span/220.0;
        int hits=0;
        for (int v=0; v<10; v++) {
            int y=Bag.Top+(int)Math.Round((37+5*v)*scale);
            if (y<0 || y>=frame.Height) return false;
            for (int u=0; u<40; u++) {
                int x=frame.Width/2+(int)Math.Round((10*u-195)*scale);
                if (x<0 || x>=frame.Width) continue;
                Color c=frame.GetPixel(x,y);
                if (c.B>165 && c.B<230 && c.B-c.R>95 && c.G>95 && c.G<155) hits++;
            }
        }
        return hits>=80;
    }

    static string PromptText(Bitmap frame)
    {
        double scale=Bag.Span>0 ? Bag.Span/220.0 : 1.0;
        int w=Math.Min(frame.Width,(int)Math.Round(440*scale));
        int y=Math.Max(0,Bag.Top+(int)Math.Round(23*scale));
        int h=Math.Min(frame.Height-y,(int)Math.Round(77*scale));
        if (h<=0 || w<=0) return "";
        using (Bitmap crop=new Bitmap(880,154,PixelFormat.Format32bppArgb)) {
            using (Graphics canvas=Graphics.FromImage(crop)) {
                canvas.InterpolationMode=InterpolationMode.HighQualityBicubic;
                canvas.DrawImage(frame,new Rectangle(0,0,crop.Width,crop.Height),
                    new Rectangle((frame.Width-w)/2,y,w,h),GraphicsUnit.Pixel);
            }
            return QuestEngine.Text(crop) ?? "";
        }
    }

    public static string PromptText(Game io)
    {
        using (Bitmap frame=io.Grab()) return PromptText(frame);
    }

    // Accept only the full action. Refuse prompts with additional text/costs.
    internal static string ActionName(string text)
    {
        string s=Regex.Replace(text.ToLowerInvariant(),@"\s+"," ").Trim();
        s=Regex.Replace(s,@"^(?:\[e\]|\(e\)|e)\s*","").TrimEnd('!',' ');
        switch (s) {
            case "make honey": return "own";
            case "collect pollen": return "empty";
            case "making honey": case "stop making honey": return "making";
            case "claim hive": return "claim";
            case "red cannon": case "fire the red cannon": case "fire red cannon":
            case "use the red cannon": case "use red cannon": return "cannon";
            default: return "";
        }
    }

    static string Read(Game io)
    {
        using (Bitmap frame=io.Grab()) {
            string action=ActionName(PromptText(frame));
            if (action=="making" || action=="own" || action=="empty") Remember(io,0);
            return action;
        }
    }

    public static bool AtHive(Game io)
    {
        string action=Read(io);
        return action=="own" || action=="making" || action=="empty";
    }

    static bool HasPrompt(Game io)
    {
        using (Bitmap frame=io.Grab()) return Blue(frame);
    }

    static bool Confirm(Game io,string action)
    {
        if (Read(io)!=action) return false;
        io.Wait(160);
        return Read(io)==action;
    }

    public static void Convert(Game io)
    {
        io.Release();
        if (!ReadyToSell(io))
            throw new InvalidOperationException("Need two readings at 95% or more to sell.");
        string action=Read(io);
        if (action=="own") {
            if (!ReadyToSell(io) || !Confirm(io,"own") || !High(io.Pollen()))
                throw new InvalidOperationException("Pollen or hive changed. Skipping sale.");
            io.Guard();
            io.Tap("e");
        } else if (action!="making") {
            throw new InvalidOperationException("Can't confirm Make Honey. Walk to your hive.");
        }
        io.Log("Making honey");
        int empty=0, stale=0, unreadable=0;
        double low=101;
        for (int i=0;i<1200;i++) {
            io.Wait(500);
            double p=io.Pollen();
            if (!(p>=0 && p<=100)) {
                empty=0;
                if (++unreadable>=4) throw new InvalidOperationException("Pollen bar hidden during conversion.");
                continue;
            }
            unreadable=0;
            if (p<low) { low=p; stale=0; }
            else if (++stale>=40) throw new InvalidOperationException("Conversion stalled. Check the hive.");
            empty=p==0 ? empty+1 : 0;
            if (empty>=2) {
                string state=Read(io);
                if (state=="own" || state=="empty") {
                    io.Log("Bag emptied at hive");
                    return;
                }
            }
        }
        throw new InvalidOperationException("Conversion timed out.");
    }

    // Bottom quarter for the hive underfoot, upper middle for the wall at spawn.
    static int Score(Bitmap frame,bool wall)
    {
        int hits=0,cols=wall ? 40 : 100,rows=wall ? 20 : 14;
        for (int i=0;i<rows;i++) {
            double v=(i+0.5)/rows;
            int y=(int)(frame.Height*(wall ? .14+.31*v : .75+.25*v));
            for (int j=0;j<cols;j++) {
                double u=(j+0.5)/cols;
                Color p=frame.GetPixel((int)(frame.Width*(wall ? .2+.6*u : u)),y);
                if (wall) {
                    int range=p.R-p.B;
                    if (p.R>50 && p.R>p.G && p.G>p.B && range>p.R*.55 &&
                        p.G-p.B>range*.63 && p.G-p.B<range*.88) hits++;
                } else {
                    foreach (int c in Gold)
                        if (Math.Abs(p.R-(c>>16))<=5 && Math.Abs(p.G-(c>>8&255))<=5 &&
                            Math.Abs(p.B-(c&255))<=5) { hits++; break; }
                }
            }
        }
        return wall ? (int)Math.Round(hits/8.0) : hits;
    }

    internal static int BestDirection(int[] scores,bool wall)
    {
        int best=0,weight=-1;
        for (int i=0;i<8;i++) {
            int w=scores[i]*2+scores[(i+7)%8]+scores[(i+1)%8];
            if (w>weight) { weight=w; best=i; }
        }
        if (scores[best]<(wall ? 18 : 40) || scores[(best+4)%8]*2>=scores[best]) return -1;
        return best;
    }

    static void Align(Game io,bool wall)
    {
        io.Release();
        io.Tilt(20);
        io.Zoom(false);
        int[] scores=new int[8];
        for (int i=0;i<8;i++) {
            io.Wait(200);
            using (Bitmap frame=io.Grab()) scores[i]=Score(frame,wall);
            io.Turn(1);
        }
        int best=BestDirection(scores,wall);
        io.Log("Hive gold "+string.Join(",",scores)+" direction "+best);
        if (best<0) throw new InvalidOperationException("Can't line up with the hive wall.");
        io.Turn(best>4 ? best-8 : best);
        io.Wait(200);
        io.Cam=io.RouteCam=wall ? 0 : 4;
    }

    public static void Prepare(Game io)
    {
        io.Release();
        double p=io.Pollen();
        if (!(p>=0 && p<=100)) throw new InvalidOperationException("Can't read pollen.");
        if (!AtHive(io)) throw new InvalidOperationException("Start on your own hive with its prompt visible.");
        if (High(p)) Convert(io);
        else if (Read(io)=="making") throw new InvalidOperationException("Wait for honey conversion to finish.");
        Align(io,false);
    }

    public static void ToRamp(Game io)
    {
        // Cam=4 points to the fields. Turn toward the ramp and keep all
        // movement expressed relative to the hive wall (RouteCam=0).
        io.RouteCam=0;
        io.Move("w",5);
        io.Steer("");
        int turn=(2-io.Cam+8)%8;
        io.Turn(turn>4 ? turn-8 : turn);
        io.Move("d",52);
        io.Steer("");
        io.Zoom(true);
    }

    public static void ToCannon(Game io)
    {
        ToRamp(io);
        io.Steer("d");
        io.Tap("space",100);
        io.Walk(2);
        io.Move("wd",1.5);
        io.Steer("d");
        Stopwatch timer=Stopwatch.StartNew();
        while (timer.ElapsedMilliseconds<9000) {
            io.Wait(15);
            if (!HasPrompt(io)) continue;
            io.Steer("");
            for (int i=0;i<6;i++) {
                io.Wait(300);
                if (Confirm(io,"cannon")) return;
                io.Move("a",1.5);
                io.Steer("");
            }
            break;
        }
        io.Release();
        throw new InvalidOperationException("Can't confirm Red Cannon.");
    }

    public static void FindHive(Game io)
    {
        io.Release();
        if (AtHive(io)) return;
        io.RouteCam=io.Cam;
        foreach (string way in new[]{"a","d"}) {
            io.Steer(way);
            for (int step=0;step<124;step++) {
                io.Walk(.5);
                if (!HasPrompt(io)) continue;
                io.Steer("");
                io.Wait(200);
                if (AtHive(io)) return;
                // Pass the current prompt before trying another. A foreign
                // hive or a claim prompt never authorizes a conversion.
                io.Steer(way);
                for (int i=0;i<6 && HasPrompt(io);i++,step++) io.Walk(.5);
            }
            io.Steer("");
        }
        throw new InvalidOperationException("Couldn't find your hive. Keeping your pollen.");
    }

    // Explicit join-only action. A missing prompt, even on repeated frames,
    // cannot establish non-ownership. Never call this as a recovery path.
    public static void ClaimMissing(Game io,bool confirmedNoHive)
    {
        io.Release();
        if (!confirmedNoHive || string.IsNullOrEmpty(io.SessionID) || owner==io.SessionID)
            throw new InvalidOperationException("No new unclaimed session confirmed.");
        if (io.Pollen()!=0 || AtHive(io))
            throw new InvalidOperationException("Hive present or bag not confirmed empty.");
        Align(io,true);
        io.Move("d",4);
        io.Move("wd",20);
        io.Steer("");
        for (int index=1;index<=6;index++) {
            io.Wait(500);
            string action=Read(io);
            if (owner==io.SessionID) {
                Remember(io,index);
                io.Log("Existing hive located. No claim attempted.");
                return;
            }
            if (action=="claim" && Confirm(io,"claim") && owner!=io.SessionID && io.Pollen()==0) {
                io.Guard();
                io.Tap("e",100);
                for (int i=0;i<10;i++) {
                    io.Wait(300);
                    if (AtHive(io)) {
                        Remember(io,index);
                        io.Log("Claimed hive "+index);
                        return;
                    }
                }
                throw new InvalidOperationException("Can't verify hive ownership. Check your hive.");
            }
            if (owner==io.SessionID || io.Pollen()!=0)
                throw new InvalidOperationException("Hive or pollen changed. Claim stopped.");
            if (index<6) {
                io.Move("a",Gap);
                io.Steer("");
            }
        }
        throw new InvalidOperationException("No free hive confirmed. Claim one manually.");
    }
}
