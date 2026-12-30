# Offline safety regression checks. No game window, keyboard or mouse access.
$ErrorActionPreference = "Stop"
$code = Get-Content (Join-Path $PSScriptRoot Hive.cs) -Raw
$code += @"
public static class Bag { public static int Span=220, Top=25; }
public class Game {
    public string SessionID="session";
    public int Cam,RouteCam,Taps;
    readonly System.Collections.Generic.Queue<double> readings;
    public Game(params double[] values) { readings=new System.Collections.Generic.Queue<double>(values); }
    public void Tap(string k,int duration=50){ if(k!="e")throw new Exception(); Taps++; }
    public void Log(string text){} public void Wait(int ms){} public void Guard(){} public void Release(){}
    public void Steer(string s){} public void Move(string s,double t){} public void Turn(int c){}
    public void Walk(double t){} public void Zoom(bool b){} public void Tilt(int v){}
    public Bitmap Grab(){return new Bitmap(640,480);}
    public double Pollen(){return readings.Dequeue();}
}
public class QuestEngine { public static string value; public static string Text(Bitmap frame){return value;} }
public static class HiveTests {
    static void Assert(bool condition) {if(!condition)throw new Exception("Failed");}
    static void Blocked(Action a){ try{a();}catch(InvalidOperationException){return;} throw new Exception("Expected stop");}
    public static void Run(){
        Assert(!Hive.ReadyToSell(new Game(94.99)));
        Assert(!Hive.ReadyToSell(new Game(96,-1)));
        Assert(!Hive.ReadyToSell(new Game(97,94)));
        Assert(Hive.ReadyToSell(new Game(95,95)));
        Assert(Hive.BestDirection(new int[]{20,30,65,28,0,0,0,0},false)==2);
        Assert(Hive.BestDirection(new int[]{65,0,0,0,65,0,0,0},false)==-1);
        Assert(Hive.ActionName("Claim Hive for 5 tickets")=="");
        Assert(Hive.ActionName("Already Claimed")=="");
        QuestEngine.value="E Make Honey";
        var a=new Game(95,95,95,95,95,40,0,0); Hive.Convert(a); Assert(a.Taps==1);
        Blocked(()=>Hive.ClaimMissing(a,true));
        var b=new Game(95,95,95,95,94.9); Blocked(()=>Hive.Convert(b)); Assert(b.Taps==0);
        QuestEngine.value="Buy item";
        var c=new Game(99,99); Blocked(()=>Hive.Convert(c)); Assert(c.Taps==0);
        var d=new Game(0); d.SessionID="another"; Blocked(()=>Hive.ClaimMissing(d,false));
        QuestEngine.value="Collect Pollen";
        var e=new Game(99,99); Blocked(()=>Hive.Convert(e)); Assert(e.Taps==0);
    }
}
"@
if ($PSVersionTable.PSEdition -eq "Core") {
    Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing.Common,System.Drawing.Primitives,System.Collections,System.Drawing,System.Text.RegularExpressions,System.Private.Windows.GdiPlus,System.Private.Windows.Core
} else {
    Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing
}
[HiveTests]::Run()
Write-Output "Hive safety checks passed."
