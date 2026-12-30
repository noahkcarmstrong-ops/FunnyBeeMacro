// Funny Bee Macro, GPL-3.0. Field map and movement based on Natro Macro.
using System;
using System.IO;
using System.Drawing;
using System.Drawing.Imaging;
using System.Collections.Generic;
using System.Globalization;
using System.Reflection;

sealed class Field {
    public string Name; public int Bees;
    public double Wide, Long;
    public override string ToString(){return Name;}
    public static Stream Resource(string name){return Assembly.GetExecutingAssembly().GetManifestResourceStream(name);}
    public static List<Field> All(){
        var result=new List<Field>();
        using(var r=new StreamReader(Resource("fields"))) {
            string line;
            while((line=r.ReadLine())!=null){
                var v=line.Split('|');
                result.Add(new Field{Name=v[0],Bees=int.Parse(v[3]),Wide=double.Parse(v[1],CultureInfo.InvariantCulture),Long=double.Parse(v[2],CultureInfo.InvariantCulture)});
            }
        }
        return result;
    }
}
sealed class Token {
    public double X,Y;
    public int Kind,Hits,Radius,Alternate,Streak;
    public long Seen,First;
    public static string[] Names={"","Honey","Focus","Tabby","Bomb","Haste","Ability"};
}

sealed class Tracker {
    readonly byte[] model;
    int[] work;
    readonly int[] edges=new int[12], found=new int[400];
    readonly double c=Math.Cos(50*Math.PI/180), s=Math.Sin(50*Math.PI/180);
    readonly int[] votes=new int[2];
    readonly double[] errors=new double[2];
    double up,back,f;
    int width,height;
    public double X,Y,Speed,Percent;
    public bool Grass;
    public Field Place;
    public readonly List<Token> Tokens=new List<Token>();
    public Tracker(Field place){
        Place=place;
        using(var r=new StreamReader(Field.Resource("model"))) model=Convert.FromBase64String(r.ReadToEnd());
        Vision.Validate(model);
        up=.9+14.6*s; back=14.6*c;
    }
    public PointF Project(double x,double y,double high){
        double d=back+y-Y,h=up-high,z=Math.Max(1,d*c+h*s);
        return new PointF((float)(width*.5+f*(x-X)/z),(float)(height*.5+f*(h*c-d*s)/z));
    }
    static int Milli(double n){return (int)Math.Round(n*1000);}
    bool MatchesSpan(int a,double half,double predicted){
        if(Math.Abs(predicted)>=half || edges[a+1]<5 || edges[a+4]<(a==0?5:3)
            || edges[a+2]>1500 || edges[a+5]>1500)return false;
        return Math.Abs((edges[a]+edges[a+3])/1000.0-2*half)<=2
            && Math.Abs((edges[a+3]-edges[a])/2000.0-predicted)<=3;
    }
    double Correct(int axis,double predicted,double half){
        int a=6*axis,b=a+3;
        bool plus=edges[a+1]>=5 && edges[a+2]<=1500;
        bool minus=edges[b+1]>=(axis==1?3:5) && edges[b+2]<=1500;
        double p=half-edges[a]/1000.0,m=edges[b]/1000.0-half;
        bool pair=plus && minus && Math.Abs(p-m)<=2;
        double diff=(pair?(p+m)/2:plus?p:m)-predicted;
        if ((!plus && !minus) || (!pair && Math.Abs(diff)>3) || Math.Abs(diff)<.35){
            votes[axis]=0; return 0;
        }
        votes[axis]=Math.Abs(errors[axis]-diff)<.65 && errors[axis]*diff>0?votes[axis]+1:1;
        errors[axis]=diff;
        if(votes[axis]<(pair?2:4))return 0;
        votes[axis]=0;
        return Math.Max(-1.25,Math.Min(1.25,diff*(pair?.65:.35)));
    }
    public unsafe int Scan(Bitmap frame,long now,double basic){
        width=frame.Width;height=frame.Height;f=height*.71407;
        if(width<640 || height<400 || width>7680 || height>4320)throw new Exception("Unsupported window size");
        int row=width/4+1, cells=row*(height/4+1);
        if(work==null || work.Length!=9*cells)work=new int[9*cells];
        int[] geo={Milli(back*c+up*s),Milli(c),Milli(up*c-back*s),Milli(s),Milli(f),Milli(up)};
        var data=frame.LockBits(new Rectangle(0,0,width,height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
        int n;
        try {
            uint* px=(uint*)data.Scan0; int pitch=data.Stride/4;
            if(pitch<width)throw new Exception("Unexpected frame stride");
            Percent=Bag.Read(px,pitch,width,height);
            Speed=Boost.Read(px,pitch,width,height,basic);
            fixed(int* tmp=work,e=edges,g=geo,o=found)
            fixed(byte* trees=model){
                Vision.edges(px,pitch,width,height,tmp,e,g);
                int grass=0;
                for(int i=0;i<8;i++){
                    PointF pt=Project(X+2.6*Math.Cos(i*Math.PI/4),Y+2.6*Math.Sin(i*Math.PI/4),0);
                    int x=(int)pt.X/4,y=(int)pt.Y/4;
                    if(x<7||x+7>=row||y<7||y+7>height/4)continue;
                    int z=tmp[(y+7)*row+x+7]-tmp[(y-7)*row+x+7]-tmp[(y+7)*row+x-7]+tmp[(y-7)*row+x-7];
                    if(z>=24 && z<183)grass++;
                }
                Grass=grass>=3 || (Math.Abs(X)<Place.Wide && Math.Abs(Y)<Place.Long &&
                    (MatchesSpan(0,Place.Wide,X)||MatchesSpan(6,Place.Long,Y)));
                double dx=Correct(0,X,Place.Wide),dy=Correct(1,Y,Place.Long);
                X+=dx;Y+=dy;
                foreach(var t in Tokens){t.X+=dx;t.Y+=dy;}
                int[] lim={Milli(-Place.Wide-X+.6),Milli(Place.Wide-X-.6),Milli(-Place.Long-Y+.6),Milli(Place.Long-Y-.6),Milli(back)};
                fixed(int* bounds=lim)n=Vision.tok(px,pitch,width,height,tmp,o,g,bounds,trees,0,null);
            }
        }finally{frame.UnlockBits(data);}
        Tokens.RemoveAll(t=>now-t.Seen>(t.Hits>=2?420:180));
        var matches=new List<Tuple<double,Token,Token>>();
        var fresh=new List<Token>();
        for(int i=0;i<n;i++){
            int j=i*5;
            double z=(up-.7)/Math.Max(.12,s+(found[j+1]*4-height*.5)/f*c);
            double x=X+(found[j]*4-width*.5)/f*z,y=Y+(z-(up-.7)*s)/c-back;
            var spot=new Token{X=x,Y=y,First=now,Seen=now,Hits=1,Kind=found[j+3],Radius=Math.Max(10,found[j+2]*4+3)};
            fresh.Add(spot);
            foreach(var t in Tokens){
                if(Math.Abs(t.X-x)>1.2 || Math.Abs(t.Y-y)>1.2)continue;
                double d=Math.Sqrt((t.X-x)*(t.X-x)+(t.Y-y)*(t.Y-y));
                bool same=t.Kind==spot.Kind;
                if(d<.9+(same && t.Hits>=2?Math.Min(.3,(now-t.Seen)*Speed/28000):0))
                    matches.Add(Tuple.Create(d+(same?0:.23)+(now-t.Seen>200?.1:0),t,spot));
            }
        }
        matches.Sort((a,b)=>a.Item1.CompareTo(b.Item1));
        foreach(var pair in matches){
            Token t=pair.Item2,spot=pair.Item3;
            if(t.Seen==now || !fresh.Remove(spot))continue;
            double share=now-t.Seen>120?.8:.55;
            t.X+=(spot.X-t.X)*share;t.Y+=(spot.Y-t.Y)*share;
            t.Hits++;t.Seen=now;t.Radius=spot.Radius;
            t.Streak=t.Kind==spot.Kind?0:t.Alternate==spot.Kind?t.Streak+1:1;
            t.Alternate=spot.Kind;
            if(t.Streak>=3){t.Kind=spot.Kind;t.Streak=0;}
        }
        Tokens.AddRange(fresh);
        return n;
    }
    public PointF Destination(long now,bool sweep=false){
        if(Math.Abs(X)>.7*Place.Wide || Math.Abs(Y)>.7*Place.Long)return PointF.Empty;
        Token best=null;double top=0;
        foreach(var t in Tokens){
            if(t.Hits<2 || now-t.Seen>130 || now-t.First>5500 || Math.Abs(t.X)>.62*Place.Wide || Math.Abs(t.Y)>.62*Place.Long)continue;
            double d=Math.Sqrt((t.X-X)*(t.X-X)+(t.Y-Y)*(t.Y-Y));
            if(d<.6)continue;
            double score=(t.Kind==3?6:t.Kind==1?1.2:2)/(d+1);
            if(score>top){top=score;best=t;}
        }
        if(best!=null)return new PointF((float)best.X,(float)best.Y);
        double a=now/1100.0;
        if(sweep)return new PointF((float)(Place.Wide*.4*Math.Sin(a*.48)),(float)(Place.Long*.4*Math.Sin(a*2)));
        return new PointF((float)(Math.Min(4,Place.Wide*.35)*Math.Sin(a)),(float)(Math.Min(3,Place.Long*.35)*Math.Sin(2*a)));
    }
}
