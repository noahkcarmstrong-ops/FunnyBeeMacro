// Funny Bee Macro, GPL-3.0. Natro paths by zaappiix, noobyguy, dully176 and SuperDadof6.
// Coordinates follow lib/Map.ahk. RouteCam changes the movement axes independently of Cam.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Text.RegularExpressions;

public static class Routes
{
    static readonly Dictionary<string,string[]> Paths = Load();
    static readonly Regex ValidStep = new Regex(
        @"^(?:(?:[wasd]{1,2}|go) \d+(?:\.\d+)?|(?:down|up) [wasd]{1,4}|turn -?[0-4]|(?:jump|wait) \d{1,5}|fire(?: [wasd]{1,2})?|portal|glide|drop)$");

    static Dictionary<string,string[]> Load()
    {
        var paths = new Dictionary<string,string[]>(StringComparer.OrdinalIgnoreCase);
        using (var reader = new StreamReader(typeof(Routes).Assembly.GetManifestResourceStream("routes")))
        {
            string line;
            while ((line = reader.ReadLine()) != null)
            {
                var fields = line.Split('|');
                if (fields.Length != 3) throw new InvalidDataException("Bad route table.");
                paths.Add(fields[0]+"|"+fields[1], fields[2].Split(';'));
            }
        }
        return paths;
    }
    static string Key(string field, string way)
    {
        return (String.Equals(way,"glide",StringComparison.OrdinalIgnoreCase) ? "walk" : way)+"|"+field;
    }
    public static bool Has(string field, string way) { return Paths.ContainsKey(Key(field,way)); }
    public static int FieldCam(string field)
    {
        int angle = 0;
        foreach (string step in Paths[Key(field,"home")])
            if (step.StartsWith("turn ")) angle -= Int32.Parse(step.Substring(5),CultureInfo.InvariantCulture);
        return (angle%8+8)%8;
    }

    // Start on the ramp, at the cannon, or in the middle of a field (home).
    public static void Run(Game io, string field, string way)
    {
        io.Release();
        string[] steps;
        if (!Paths.TryGetValue(Key(field,way),out steps))
            throw new InvalidOperationException("No "+way+" route for "+field);
        way = way.ToLowerInvariant();
        io.RouteCam = way == "home" ? FieldCam(field) : 0;
        if (way == "home" && io.Cam != io.RouteCam)
            throw new InvalidOperationException("Face the known field direction before walking home.");
        io.Log("Route "+way+" "+field);
        Execute(io,steps,way=="glide");
    }
    public static void Steps(Game io, string[] steps) { Execute(io,steps,false); }

    static void Execute(Game io, string[] steps, bool hop)
    {
        string keys = "";
        long due = 0;
        var clock = new Stopwatch();
        try
        {
            foreach (string step in steps)
            {
                if (!ValidStep.IsMatch(step)) throw new InvalidDataException("Unknown route step: "+step);
                if (step=="glide" && io.Glider!="Glider")
                    throw new InvalidOperationException("This flight needs a Glider.");
            }
            io.Steer("");
            foreach (string step in steps)
            {
                io.Guard();
                var parts = step.Split(' ');
                string op = parts[0], arg = parts.Length==2 ? parts[1] : "";
                switch (op)
                {
                    case "turn":
                        io.RouteCam = (io.RouteCam+8+Int32.Parse(arg,CultureInfo.InvariantCulture))%8;
                        break;
                    case "down":
                        foreach (char key in arg) if (keys.IndexOf(key)<0) keys+=key;
                        io.Steer(keys);
                        break;
                    case "up":
                        foreach (char key in arg) keys=keys.Replace(key.ToString(),"");
                        io.Steer(keys);
                        break;
                    case "go":
                        if (keys=="") throw new InvalidDataException("Walk without a heading.");
                        io.Walk(Double.Parse(arg,CultureInfo.InvariantCulture));
                        break;
                    case "jump": io.Tap("space",Int32.Parse(arg)); break;
                    case "wait":
                        int delay=Int32.Parse(arg);
                        if (clock.IsRunning) {
                            due+=delay;
                            WaitFlight(io,clock,due);
                        } else io.Wait(delay);
                        break;
                    case "fire":
                        Confirm(io,"cannon");
                        io.Down("e");
                        clock.Restart();
                        due=100;
                        try {
                            io.Steer(keys=arg);
                            WaitFlight(io,clock,due);
                        } finally { io.Up("e"); }
                        break;
                    case "portal":
                        io.Steer(keys="");
                        io.Wait(200);
                        Confirm(io,"portal");
                        io.Tap("e",60);
                        io.Wait(1500);
                        break;
                    case "glide":
                        io.Tap("space",1);
                        io.Wait(1);
                        io.Tap("space",1);
                        break;
                    case "drop": io.Tap("space",1); break;
                    default:
                        double tiles=Double.Parse(arg,CultureInfo.InvariantCulture);
                        io.Steer(keys=op);
                        if (hop && tiles>=14 && io.Glider!="None" && io.Speed<=60)
                            HopWalk(io,tiles);
                        else io.Walk(tiles);
                        break;
                }
            }
            io.Steer("");
            int turn = (io.RouteCam-io.Cam+8)%8;
            if (turn!=0) io.Turn(turn>4 ? turn-8 : turn);
        }
        finally { io.Release(); }
    }

    static void Confirm(Game io, string action)
    {
        string prompt=Regex.Replace(Hive.PromptText(io) ?? "",@"\s+"," ").Trim();
        bool verified = action=="cannon" ? Hive.ActionName(prompt)=="cannon" :
            Regex.IsMatch(prompt, @"^(?:(?:\[e\]|\(e\)|e)\s*)?(?:use (?:the )?)?(?:[a-z]+ )?(?:portal|teleporter)!?$",
                          RegexOptions.IgnoreCase) && !Regex.IsMatch(prompt,@"buy|cost|spend|item|ticket|honey",RegexOptions.IgnoreCase);
        if (!verified)
            throw new InvalidOperationException("Can't verify "+action+". Stopped before pressing E.");
        io.Guard();
    }

    // Anchor every wait to launch instead of accumulating delays between actions.
    static void WaitFlight(Game io, Stopwatch clock, long due)
    {
        int remaining=(int)(due-clock.ElapsedMilliseconds);
        if (remaining>0) io.Wait(remaining);
        if (clock.ElapsedMilliseconds-due>150)
            throw new InvalidOperationException("Flight interrupted. Check your landing.");
    }

    // Same hop phases as HopWalk. Flight ticks use glide speed, ground ticks use live speed.
    static void HopWalk(Game io, double left)
    {
        while (left>13 && io.Speed<=60)
        {
            double speed=io.Speed;
            double glide=io.Glider=="Glider" ? 66 : Math.Max(30,speed);
            io.Tap("space",60);
            io.Wait(300);
            io.Tap("space",40);
            io.Wait(430);
            io.Tap("space",30);
            io.Wait(220);
            left-=(speed*.40 + glide*.46 + io.Speed*.22)/4;
        }
        if (left>0) io.Walk(left);
    }
}
