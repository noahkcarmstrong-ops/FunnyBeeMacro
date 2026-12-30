// GPL-3.0. Screen pixels and standard Windows input only.
using System;
using System.IO;
using System.Drawing;
using System.Drawing.Imaging;
using System.Diagnostics;
using System.Windows.Forms;
using System.Runtime.InteropServices;
using System.Linq;
using System.Threading;

sealed class Overlay:Form {
    public Tracker Data;
    public long Now; public Rectangle[] Mobs=new Rectangle[0];
    public Overlay(){
        FormBorderStyle=FormBorderStyle.None; ShowInTaskbar=false;TopMost=true;
        DoubleBuffered=true; BackColor=TransparencyKey=Color.Magenta;
        Font=new Font("Segoe UI",9,FontStyle.Bold);
    }
    protected override bool ShowWithoutActivation {get{return true;}}
    protected override CreateParams CreateParams {get{var p=base.CreateParams;p.ExStyle|=0x080800A0;return p;}}
    protected override void OnPaint(PaintEventArgs e){
        if(Data==null)return;
        var g=e.Graphics;foreach(var m in Mobs){g.DrawRectangle(Pens.Red,m);LabelAt(g,"Mob",m.X,m.Y-20);} double a=Data.Place.Wide,b=Data.Place.Long;
        using(var pen=new Pen(Color.SpringGreen,2))
            g.DrawPolygon(pen,new[]{Data.Project(-a,b,0),Data.Project(a,b,0),Data.Project(a,-b,0),Data.Project(-a,-b,0)});
        foreach(var t in Data.Tokens){
            if(Now-t.Seen>240 || (t.Seen!=Now && t.Hits<2))continue;
            var p=Data.Project(t.X,t.Y,.7);int r=t.Radius;
            using(var pen=new Pen(t.Seen==Now?Color.Cyan:Color.CadetBlue,2))
                g.DrawRectangle(pen,p.X-r,p.Y-r,r*2,r*2);
            LabelAt(g,Token.Names[t.Kind],p.X-r,p.Y-r-19);
        }
        LabelAt(g,Data.Place.Name+" (estimate)    "+Data.Percent.ToString("0.0")+"%    Speed "+Data.Speed.ToString("0.#")+"    F3 Stop",14,Height-50);
    }
    void LabelAt(Graphics g,string text,float x,float y){
        g.FillRectangle(Brushes.Black,x,y,g.MeasureString(text,Font).Width+6,19);
        g.DrawString(text,Font,Brushes.White,x+3,y);
    }
}
