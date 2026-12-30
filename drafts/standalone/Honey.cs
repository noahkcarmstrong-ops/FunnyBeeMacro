// Funny Bee Macro (GPL-3.0). Same ten 6x8 digit templates, aspect ratio
// and confidence tests as lib/Honey.ahk. Zero means no trustworthy reading.
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Text;
using System.Text.RegularExpressions;

public static unsafe class Honey
{
    const int Width=216, Height=35;
    static readonly byte[][] Shapes={
        new byte[]{5,47,74,67,37,3,52,77,42,54,85,37,83,62,2,0,59,85,89,43,0,0,57,90,87,44,0,0,57,89,81,60,2,3,62,78,43,81,55,64,87,33,0,37,86,72,25,1,138},
        new byte[]{9,31,69,81,11,0,23,56,86,88,14,0,0,4,75,88,15,0,0,4,75,88,15,0,0,4,75,89,16,0,0,4,75,88,15,0,32,57,84,89,62,35,56,72,82,88,71,57,115},
        new byte[]{13,40,81,62,25,4,32,57,43,65,87,47,0,0,0,6,78,60,0,0,0,30,83,39,0,2,33,78,56,7,0,30,86,75,14,0,45,85,88,67,46,14,77,89,89,88,87,80,129},
        new byte[]{26,51,82,78,33,10,36,56,40,70,90,48,0,0,0,25,88,46,0,6,57,80,68,11,0,9,44,68,73,28,0,0,0,2,83,78,42,40,38,41,89,79,46,74,90,86,50,16,126},
        new byte[]{0,0,16,79,68,4,0,9,69,90,89,16,1,47,71,47,88,12,14,79,38,38,88,11,62,74,31,52,88,31,86,90,90,90,90,88,6,6,6,52,90,26,0,0,0,34,81,10,144},
        new byte[]{16,71,85,88,81,28,42,86,62,60,50,12,50,82,31,28,12,0,35,64,62,83,68,26,2,4,0,28,81,78,0,0,0,0,65,87,62,57,56,61,89,60,24,66,89,81,30,7,127},
        new byte[]{0,19,51,86,50,8,34,81,63,59,48,11,76,61,3,0,0,0,88,62,50,59,49,12,88,71,40,44,77,61,82,55,1,0,55,87,52,76,26,18,72,58,3,41,79,83,53,9,136},
        new byte[]{66,88,85,88,89,72,35,55,56,62,88,71,0,0,1,40,79,22,0,0,12,79,48,1,0,1,51,87,15,0,0,4,83,78,1,0,0,15,89,62,0,0,0,14,84,42,0,0,128},
        new byte[]{16,56,65,69,61,18,54,80,18,11,73,45,51,72,10,2,61,40,11,59,79,69,62,7,27,60,31,64,78,41,78,47,0,2,60,86,70,71,12,5,69,80,7,47,88,86,44,10,136},
        new byte[]{18,51,67,71,36,2,67,71,14,30,80,33,90,49,0,0,60,76,55,77,45,50,83,85,9,33,42,23,66,84,0,0,0,13,72,62,16,57,59,69,82,20,9,57,90,63,17,0,138},
    };

    public static long Read(Bitmap frame)
    {
        if (frame==null || frame.Width<400 || frame.Height<60) return 0;
        int h=Math.Min(frame.Height,240);
        BitmapData bits=frame.LockBits(new Rectangle(0,0,frame.Width,h),
            ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
        bool[] ink=new bool[Width*Height];
        try {
            uint* pixels=(uint*)bits.Scan0;
            int pitch=bits.Stride/4;
            if (Bag.Read(pixels,pitch,frame.Width,h)<0) return 0;
            double scale=Bag.Span/220.0;
            double step=Math.Round(scale*20)/20;
            if (Math.Abs(scale/step-1)<.012) scale=step;
            int top=Bag.Top-(int)Math.Round(scale*5);
            if (top<0 || top+Math.Round((Height-1)*scale)>=h) return 0;
            for (int x=0;x<Width;x++) {
                int px=frame.Width/2+(int)Math.Round((x-239)*scale);
                if (px<0 || px>=frame.Width) return 0;
                for (int y=0;y<Height;y++) {
                    int py=top+(int)Math.Round(y*scale);
                    int c=(int)pixels[py*pitch+px],r=c>>16&255,g=c>>8&255,b=c&255;
                    ink[y*Width+x]=r>190 && g>160 && r-b>70 && r-g<70;
                }
            }
        } finally { frame.UnlockBits(bits); }
        return Digits(ink);
    }

    static long Digits(bool[] ink)
    {
        StringBuilder text=new StringBuilder();
        int tall=0,prev=0,start=-1,top=Height,low=0;
        for (int x=0;x<=Width;x++) {
            bool any=false;
            for (int y=0;x<Width && y<Height;y++) {
                if (!ink[y*Width+x]) continue;
                top=Math.Min(top,y);
                low=Math.Max(low,y+1);
                any=true;
            }
            if (any) {
                if (start<0) start=x;
                continue;
            }
            if (start<0) continue;
            int wide=x-start,high=low-top;
            if (wide>=2) {
                if (tall==0) tall=high;
                if (prev>0 && start-prev>tall*.7) break; // rate suffix
                prev=x;
                if (high<tall*.65) text.Append(',');
                else {
                    int digit=Match(ink,start,top,wide,high);
                    if (digit<0) return 0;
                    text.Append((char)('0'+digit));
                }
            }
            start=-1;
            top=Height;
            low=0;
        }
        string raw=text.ToString();
        long value;
        return Regex.IsMatch(raw,@"^\d{1,3}(,\d{3})*$") &&
            long.TryParse(raw.Replace(",",""),out value) ? value : 0;
    }

    static int Match(bool[] ink,int start,int top,int wide,int high)
    {
        int* look=stackalloc int[48];
        for (int j=0;j<8;j++) {
            for (int i=0;i<6;i++) {
                int sum=0;
                for (int v=0;v<3;v++) {
                    int y=top+((j*3+v)*2+1)*high/48;
                    for (int u=0;u<3;u++) {
                        int x=start+((i*3+u)*2+1)*wide/36;
                        if (ink[y*Width+x]) sum++;
                    }
                }
                look[j*6+i]=sum*10;
            }
        }
        double best=double.MaxValue,next=double.MaxValue;
        int digit=-1;
        for (int n=0;n<10;n++) {
            double mismatch=Math.Abs(wide*200.0/high-Shapes[n][48]);
            for (int k=0;k<48;k++) mismatch+=Math.Abs(look[k]-Shapes[n][k]);
            if (mismatch<best) { next=best;best=mismatch;digit=n; }
            else if (mismatch<next) next=mismatch;
        }
        return next<best*1.06 || best>1500 ? -1 : digit;
    }
}
