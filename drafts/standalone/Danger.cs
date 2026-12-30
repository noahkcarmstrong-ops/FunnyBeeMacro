// GPL-3.0. Health-bar detector and four-step escape planner from lib/Danger.ahk
// and FunnyBeeMacro.ahk BestEscape. One instance per field.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;

public sealed unsafe class Danger
{
    sealed class Foe {
        public double X,Y;
        public long Time;
        public bool Boss,Ghost;
        public int Hits;
        public Rectangle Box;
    }
    static readonly double[] DX={0,.707,1,.707,0,-.707,-1,-.707};
    static readonly double[] DY={1,.707,0,-.707,-1,-.707,0,.707};
    static readonly double Cos=Math.Cos(50*Math.PI/180), Sin=Math.Sin(50*Math.PI/180);
    static readonly Rectangle[] Empty=new Rectangle[0];
    readonly Stopwatch timer=Stopwatch.StartNew();
    readonly bool[] safe=new bool[8];
    readonly List<Foe> tracked=new List<Foe>();
    readonly List<Foe> fresh=new List<Foe>();
    readonly List<Rectangle> boxes=new List<Rectangle>();
    readonly List<PointF>[] paths={new List<PointF>(),new List<PointF>(),new List<PointF>(),new List<PointF>(),new List<PointF>()};
    public Rectangle[] Boxes {get;private set;}
    double health=1, best, widthLimit, lengthLimit;
    int escape;
    public Danger(){Boxes=Empty;}

    static bool Near(uint c,int r,int g,int b,int t){
        return Math.Abs(((int)c>>16&255)-r)<=t && Math.Abs(((int)c>>8&255)-g)<=t && Math.Abs(((int)c&255)-b)<=t;
    }
    static bool Green(uint c){
        return (c>>16&255)<=57 && (c>>16&255)>=5 && (c>>8&255)>=206 && (c&255)>=44 && (c&255)<=96;
    }
    static bool Red(uint c){return Near(c,106,19,27,24);}
    static bool BarColor(uint c){return Green(c)||Red(c);}
    static bool Dark(uint c){return (c>>16&255)<75 && (c>>8&255)<75 && (c&255)<75;}
    static bool Framed(uint* p,int pitch,int h,int x,int y,double scale){
        bool up=false,down=false;
        for(int i=6;i<=13;i++){
            int d=(int)Math.Round(scale*i);
            if(y>=d && Dark(p[(y-d)*pitch+x]))up=true;
            if(y+d<h && Dark(p[(y+d)*pitch+x]))down=true;
        }
        return up && down;
    }
    static double ReadHealth(uint* p,int pitch,int w,int h,double scale){
        int y=Bag.Span>0?(int)Math.Round(Math.Max(10*scale,Bag.Top-6*scale)):20;
        int start=w-(int)Math.Round(134*scale),end=w-(int)Math.Round(33*scale);
        if(y<0||y>=h||start<0||end-start<8||end+2>=w)return 1;
        uint* row=p+y*pitch;
        int a=(int)row[start],r=a>>16&255,g=a>>8&255,b=a&255;
        int hi=Math.Max(r,Math.Max(g,b)),lo=Math.Min(r,Math.Min(g,b));
        if(hi<=205||hi-lo<=120||!Near(row[start+3],r,g,b,30)||
            !Framed(p,pitch,h,start+4,y,scale)||!Framed(p,pitch,h,(start+end)/2,y,scale)||
            !Framed(p,pitch,h,end-1,y,scale))return 1;
        int e=start;
        while(e<end && (Near(row[e+1],r,g,b,45)||Near(row[e+2],r,g,b,45)))e++;
        return (e-start+6*scale)/(end-start+6*scale);
    }
    void Detect(uint* p,int stride,int w,int h,double scale){
        for(int y=(int)(100*scale);y<h-130*scale;y+=2){
            uint* row=p+y*stride;
            for(int x=(int)(275*scale);x<w-45*scale;x+=3){
                if(!Green(row[x])||!Green(row[x+1])||!Green(row[x+2]))continue;
                int skip=0;
                foreach(var f in fresh){
                    Rectangle b=f.Box;
                    if(x>=b.Left-6 && x<=b.Right+5 && y>=b.Top && y<b.Top+b.Width/3+8){skip=b.Right+6;break;}
                }
                if(skip>0){x=skip;continue;}
                int left=x,right=x+2;
                while(left>1 && x-left<4 && Green(row[left-1]))left--;
                // HP text can interrupt the color run.
                for(int lim=5;lim<=65;lim+=60){
                    int gap=0;bool red=false;right=x+2;
                    for(int i=x+3;i<w-4 && gap<=lim;i++){
                        bool isRed=Red(row[i]);
                        if((!red && Green(row[i])) || isRed){
                            if(gap>5 && (!BarColor(row[i+1]) || !BarColor(row[i+2]))){gap++;continue;}
                            right=i;gap=0;red|=isRed;
                        }else gap++;
                    }
                    if(right-left+1>=40)break;
                }
                int span=right-left+1;
                if(span<40 || span>500){x+=2;continue;}
                int top=y,bottom=y;
                while(top>1 && Green(p[(top-1)*stride+left+2]))top--;
                while(bottom<h-2 && bottom-top<200 && Green(p[(bottom+1)*stride+left+2]))bottom++;
                int height=bottom-top+1;
                if(height*14<span || height*3>span)continue;
                int most=0;
                for(int j=0;j<4 && j<height;j++){
                    int count=0;
                    for(int i=left;i<=right;i++)if(BarColor(p[(top+j)*stride+i]))count++;
                    most=Math.Max(most,count);
                }
                if(most*100<span*62 || !Green(p[(top+height/2)*stride+left+1]) || !Green(p[(bottom-1)*stride+left+1]))continue;
                bool boss=false;
                for(int i=4;i<54 && top>i;i++){
                    uint c=p[(top-i)*stride+left+4];
                    if(Near(c,160,116,74,16)||Near(c,84,61,42,10)){boss=true;break;}
                }
                Foe hit=null;
                foreach(var f in fresh)
                    if(Math.Abs(top-f.Box.Top)<span/3+10 && left<f.Box.Right && right>=f.Box.Left){hit=f;break;}
                if(hit==null && fresh.Count<12){hit=new Foe();fresh.Add(hit);}
                if(hit!=null && hit.Box.Width<span){hit.Box=new Rectangle(left,top,span,height);hit.Boss=boss;}
                x=right+6;
            }
        }
    }

    static bool Grass(uint* p,int stride,int w,int h,double side,double ahead){
        double d=14.6*Cos+ahead,up=.9+14.6*Sin,z=d*Cos+up*Sin;
        int x=(int)(w*.5+h*.71407*side/z),y=(int)(h*.5+h*.71407*(up*Cos-d*Sin)/z);
        if(x<28||x+28>=w||y<28||y+28>=h)return false;
        int count=0;
        for(int j=-28;j<28;j+=4)for(int i=-28;i<28;i+=4){
            int c=(int)p[(y+j)*stride+x+i],m=Math.Max(c>>16&255,c&255),g=c>>8&255;
            if(g>m+18 && (g>112 || (g-m)*100>g*42))count++;
        }
        return count>=20 && count<=182;
    }
    public void Scan(Bitmap bmp,double x,double y){
        fresh.Clear();boxes.Clear();
        int w=bmp.Width,h=bmp.Height;
        double scale=Bag.Span>0?Math.Max(.6,Math.Min(4.2,Bag.Span/220.0)):1;
        var data=bmp.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
        double hp;
        try{
            uint* p=(uint*)data.Scan0;
            int stride=data.Stride/4;
            if(stride<w)throw new ArgumentException("Invalid frame stride");
            Detect(p,stride,w,h,scale);
            hp=ReadHealth(p,stride,w,h,scale);
            for(int i=0;i<8;i++)safe[i]=i==0?
                Grass(p,stride,w,h,-1.6,3.4)||Grass(p,stride,w,h,1.6,3.4):
                Grass(p,stride,w,h,DX[i]*2.6,DY[i]*2.6);
        }finally{bmp.UnlockBits(data);}
        long now=timer.ElapsedMilliseconds;
        double focal=h*.71407;
        foreach(var mob in fresh){
            var bar=mob.Box;
            double depth=12.6*140*h/1009/bar.Width;
            mob.X=x+(bar.Left+(bar.Width-1)*.5-w*.5)*depth/focal;
            mob.Y=y+depth*(Cos+(h*.5-bar.Top)*Sin/focal)-14.6*Cos;
            mob.Time=now;mob.Hits=1;
            double nearest=Double.MaxValue;
            Foe match=null;
            foreach(var old in tracked){
                long age=now-old.Time;
                if(age>500||old.Ghost)continue;
                double dx=old.X-mob.X,dy=old.Y-mob.Y,dist=Math.Sqrt(dx*dx+dy*dy);
                if(dist<nearest && dist<3+age*.009){match=old;nearest=dist;}
            }
            if(match!=null){
                if(!match.Box.IsEmpty)mob.Hits=match.Hits+1;
                tracked.Remove(match);
            }
            if(mob.Boss||mob.Hits>=2)boxes.Add(bar);
        }
        Boxes=boxes.Count>0?boxes.ToArray():Empty;
        tracked.RemoveAll(f=>(f.Ghost && fresh.Count>0) || now-f.Time>=(f.Ghost?900:f.Y<y-4?1800:500));
        foreach(var f in tracked)f.Box=Rectangle.Empty;
        tracked.AddRange(fresh);
        if(hp<health-.035 && tracked.Count==0)
            tracked.Add(new Foe{Ghost=true,Hits=2,X=x,Y=y+.3,Time=now});
        health=hp;
    }

    // Search four moves ahead, allowing each foe to chase the player at every step.
    public bool Evade(double x,double y,double wide,double length,out PointF destination){
        destination=new PointF((float)x,(float)y);
        var near=paths[0];near.Clear();
        foreach(var mob in tracked){
            if(!mob.Boss && mob.Hits<2)continue;
            double radius=mob.Boss?9+(1-health)*4:5.2+(1-health)*6;
            double dx=x-mob.X,dy=y-mob.Y;
            if(dx*dx+dy*dy<radius*radius)near.Add(new PointF((float)mob.X,(float)mob.Y));
        }
        if(near.Count==0)return false;
        widthLimit=wide*.62;lengthLimit=length*.62;
        escape=-1;best=Double.NegativeInfinity;
        Plan(x,y,0,99,-1);
        if(escape>=0)destination=new PointF((float)(x+DX[escape]*1.3),(float)(y+DY[escape]*1.3));
        return true; // no safe step means stand still, not resume chasing tokens
    }
    void Plan(double x,double y,int depth,double low,int first){
        for(int i=0;i<8;i++){
            if(depth==0 && !safe[i])continue;
            double nx=x+1.8*DX[i],ny=y+1.8*DY[i];
            if(Math.Abs(nx)>Math.Max(widthLimit,Math.Abs(x)) || Math.Abs(ny)>Math.Max(lengthLimit,Math.Abs(y)))continue;
            var next=paths[depth+1];next.Clear();
            double nearest=99;
            foreach(var foe in paths[depth]){
                double dx=nx-foe.X,dy=ny-foe.Y,d=Math.Max(.01,Math.Sqrt(dx*dx+dy*dy)),go=Math.Min(1.3,d);
                next.Add(new PointF((float)(foe.X+dx*go/d),(float)(foe.Y+dy*go/d)));
                nearest=Math.Min(nearest,d-go);
            }
            double worst=Math.Min(low,nearest);
            if(worst+8<=best)continue;
            if(depth==3){
                double score=worst+nearest*.35-(Math.Abs(nx)/widthLimit+Math.Abs(ny)/lengthLimit)*.496;
                if(score>best){best=score;escape=first;}
            }else Plan(nx,ny,depth+1,worst,depth==0?i:first);
        }
    }
}
