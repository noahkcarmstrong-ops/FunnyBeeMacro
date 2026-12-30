using System;
using System.IO;
using System.Drawing;
using System.Linq;
using System.Threading;
using System.Windows.Forms;
using System.Runtime.InteropServices;
sealed partial class Bee:Form {
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [STAThread] static int Main(string[] args){
        if(args.Length==2 && args[0]=="--replay")return Replay(args[1]);
        SetProcessDPIAware(); Application.EnableVisualStyles();
        using(var mutex=new Mutex(true,"FunnyBeeStandalonePreview")){
            if(!mutex.WaitOne(0))return 0;
            using(var ui=new Bee(args.Length==1 && args[0]=="--smoke"))Application.Run(ui);
        }
        return 0;
    }
    static int Replay(string path){
        try{
            var t=new Tracker(Field.All().Single(a=>a.Name=="Rose"));
            var lines=new System.Collections.Generic.List<string>();
            foreach(var file in Directory.GetFiles(path,"*.jpg").OrderBy(n=>n)){
                using(var img=new Bitmap(file)){
                    if(img.Width<640 || img.Height<400)continue;
                    int n=t.Scan(img,lines.Count*160,28);
                    lines.Add(Path.GetFileName(file)+" "+n+" "+t.Percent+" "+t.Speed+" "+t.Grass);
                    if(Path.GetFileName(file)=="lost.jpg"){
                        var check=new Tracker(t.Place);
                        for(int i=0;i<8;i++)check.Scan(img,80*i,28);
                        lines.Add("Repeated lost.jpg: "+check.Grass+" X="+check.X+" Y="+check.Y);
                    }
                }
            }
            File.WriteAllLines(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"replay.txt"),lines);
            return lines.Count>0?0:2;
        }catch(Exception ex){File.WriteAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"replay.txt"),ex.ToString());return 1;}
    }
}
