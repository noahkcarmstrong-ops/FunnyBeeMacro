// Funny Bee Macro, GPL-3.0. Buff reader ported from lib/Walk.ahk and
// FunnyBeeMacro.ahk. Template rows from lib/Images.ahk, credit to Natro Macro.
using System;
public static unsafe class Boost {
    static readonly uint[] Oil = { 0xFEC650,0xFEC650,0xFCC44F,0xD6A745,0xAD893D,0x836B38,0x735F35,0x60543B,0x4D4639,0x4A4439,0x4A4439,0x4A4439,0x574D3A,0x705E38,0x796436,0x9E7E3B,0xC69B42,0xECB84B,0xFEC650,0xFEC650 };
    static readonly uint[] Smoothie = { 0xFEC650,0xFAC34F,0xE8B54A,0xA4833C,0x796337,0x63563B,0x4A4539,0x4A4439,0x4A4439,0x4A4439,0x4A4439,0x4A4439,0x4A4439,0x4A4439,0x4A4439,0x584E3A,0x6F5E38,0x756035,0x766135,0x8D7239,0xB08B3D,0xCFA244,0xF4BE4D,0xFEC650 };
    static readonly uint[] BearBrown = { 0xA17D55,0xA17D55,0xD0BCA4,0xB3A596,0x524C48,0x302E2D,0x302E2D,0x524C48,0xB3A596,0xD0BCA4,0xA17D55,0xA17D55 };
    static readonly uint[] BearBlack = { 0x656C73,0x666D73,0x797A75,0xD0B982,0xB9A171,0x534C3F,0x302E2D,0x302E2D,0x534C3F,0xB9A171,0xD0B982,0x797A75,0x666D73,0x656C73 };
    static readonly uint[] BearPanda = { 0xC0BDB6,0xBFBCB5,0xCFCDC5,0xE0DDD7,0xEAE8E5,0xBDBBB9,0x555351,0x302E2D,0x302E2D,0x555351,0xBDBBB9,0xEAE8E5,0xE0DDD7,0xCFCDC5,0xBFBCB5,0xC0BDB6 };
    static readonly uint[] BearPolar = { 0xDCDCDB,0xDCDCDB,0xD8D9D9,0xB4BCC6,0x8E959C,0x49494A,0x302E2D,0x302E2D,0x49494A,0x8E959C,0xB4BCC6,0xD8D9D9,0xDCDCDB,0xDCDCDB };
    static readonly uint[] BearGummy = { 0xA2B1DF,0xA1B2DF,0x9CB4DB,0x98A6B1,0x83ACA5,0x45C89E,0x31CF9B,0x31CF9B,0x45C89E,0x83ACA5,0x98A6B1,0x9CB4DB,0xA1B2DF,0xA2B1DF };
    static readonly uint[] BearScience = { 0xB38D4C,0xB48E4C,0xBC9755,0xDEBE7C,0xB9A171,0x534C3F,0x302E2D,0x302E2D,0x534C3F,0xB9A171,0xDEBE7C,0xBC9755,0xB48E4C,0xB38D4C };
    static readonly uint[] BearMother = { 0xBDAF6D,0xBDAF6D,0xBEB06E,0xD1C384,0xE6D99E,0xDED096,0x7C6F46,0x43371B,0x413519,0x534627,0xAFA06E,0xE4D79D,0xD0C383,0xBEB06E,0xBDAF6D,0xBDAF6D };
    static readonly string[][] Digits = {
        "..###..|.#####.|##...##|##...##|#.....#|#.....#|#.....#|#.....#|##...##|##...##|.#####.|..###..".Split('|'),
        ".#|##|.#|.#|.#|.#|.#|.#|.#|.#|.#|.#".Split('|'),
        "..###..|.######|##...##|......#|.....##|....##.|...##..|.###...|.##....|##.....|#######|#######".Split('|'),
        "..###..|.#####.|.#...##|.....##|....###|....###|.....##|......#|......#|##...##|######.|..###..".Split('|'),
        "......##.|.....###.|....####.|...##.##.|...##.##.|..##..##.|.##...##.|#########|#########|......##.|......##.|......##.".Split('|'),
        "#######|#######|##.....|#####..|######.|.#...##|......#|......#|.....##|....###|######.|####...".Split('|'),
        "..###..|..##...|.##....|##.....|#####..|#######|##...##|#.....#|##...##|#######|..###..".Split('|'),
        "#######|#######|.....##|.....#.|....##.|....#..|...##..|...##..|..##...|..##...|..#....|.##....".Split('|'),
        "..###..|.#####.|##...##|##...##|.##.##.|.#####.|##...##|#.....#|#.....#|##...##|#######|..###..".Split('|'),
        "..###..|#######|##...##|#.....#|##...##|#######|..#####|.....##|....##.|...##..|..###..".Split('|'),
    };
    static readonly uint[][] Bears = { BearBrown, BearBlack, BearPolar, BearPanda, BearMother, BearScience };
    static int B(uint c){return (int)c & 255;}
    static int R(uint c){return B(c>>16);}
    static int G(uint c){return B(c>>8);}
    static int Low(uint c){return Math.Min(R(c), Math.Min(G(c),B(c)));}
    static int High(uint c){return Math.Max(R(c), Math.Max(G(c),B(c)));}
    static bool Gray(uint c,int low,int high,int spread){
        int lo=Low(c),hi=High(c);
        return lo>=low && hi<=high && hi-lo<=spread;
    }
    static bool Close(uint c,uint d,int tol){
        return Math.Abs(R(c)-R(d))<=tol && Math.Abs(G(c)-G(d))<=tol && Math.Abs(B(c)-B(d))<=tol;
    }
    static bool Matches(uint* row,int width,uint[] sample,int tol){
        for(int x=0;x<=width-sample.Length;x++){
            if(!Close(row[x],sample[0],tol)) continue;
            int i=1;
            while(i<sample.Length && Close(row[x+i],sample[i],tol))i++;
            if(i==sample.Length)return true;
        }
        return false;
    }
    static bool Haste(uint* p,int stride){
        uint* last=p+stride*37;
        if(Close(last[2],0xf0f0f0,6) && Close(last[18],0xf0f0f0,6) && Close(last[35],0xf0f0f0,6)
            && Close(last[2-stride],0xf0f0f0,6) && High(p[stride*31+9])>90)return true;
        if(!Gray(p[stride*19+22],102,150,24))return false;
        for(int y=36;y>=34;--y){
            uint* a=p+y*stride;
            if(!Close(a[4],0xf0f0f0,28)||!Close(a[11],0xf0f0f0,28)||!Close(a[35],0xf0f0f0,28))continue;
            a-=stride*9;
            if(Gray(a[6],66,165,38)&&Gray(a[8],66,165,38)&&Gray(a[9],66,165,38))return true;
        }
        return false;
    }
    static bool Face(uint* p,int s){
        if(B(p[34*s+19])<100 && B(p[17*s+14])<115 && B(p[17*s+24])<115 &&
            Low(p[21*s+19])>170 && Low(p[30*s+3])>165 && Low(p[30*s+35])>165)return true;
        uint muzzle=p[28*s+17], cheek=p[22*s+4];
        return R(muzzle)>165 && R(muzzle)-B(muzzle)>40 && R(muzzle)>G(muzzle)
            && High(p[18*s+14])<75 && High(p[18*s+24])<75
            && High(cheek)>70 && High(cheek)<130 && High(cheek)-Low(cheek)<25;
    }
    // Flood-fill white text in the lower-right corner. Strip border-connected
    // backgrounds first, then compare remaining components with the stack font.
    static int Stack(uint* p,int s){
        const int w=24,h=18;
        byte* mask=stackalloc byte[w*h];
        int* queue=stackalloc int[w*h];
        for(int y=0;y<h;y++)
            for(int x=0;x<w;x++)mask[y*w+x]=(byte)(Low(p[(20+y)*s+14+x])>=170?1:0);
        int number=0;
        for(int pass=0;pass<2;pass++)
        for(int x=0;x<w;x++)
        for(int y=0;y<h;y++){
            if(pass==0 && x>0 && x<w-1 && y>0 && y<h-1)continue;
            int k=y*w+x;
            if(mask[k]!=1)continue;
            int tail=1,left=x,right=x,top=y,bottom=y;
            queue[0]=k;mask[k]=2;
            for(int i=0;i<tail;i++){
                int u=queue[i]%w,v=queue[i]/w;
                left=Math.Min(left,u);right=Math.Max(right,u);top=Math.Min(top,v);bottom=Math.Max(bottom,v);
                for(int dy=-1;dy<=1;dy++)
                for(int dx=-1;dx<=1;dx++){
                    if(pass==0 && dx*dy!=0)continue;
                    int xx=u+dx, yy=v+dy;
                    if(xx<0||xx>=w||yy<0||yy>=h)continue;
                    int index=yy*w+xx;
                    if(mask[index]==1){queue[tail++]=index;mask[index]=2;}
                }
            }
            if(pass==1 && bottom-top+1>=10){
                int best=27,digit=-1;
                for(int d=0;d<10;d++){
                    string[] rows=Digits[d];
                    int sw=rows[0].Length;
                    if(Math.Abs(sw-(right-left+1))>2)continue;
                    for(int shift=-1;shift<=1;shift++){
                        int off=0;
                        for(int j=0;j<Math.Max(rows.Length,bottom-top+1);j++)
                        for(int i=0;i<=Math.Max(sw,right-left+1);i++){
                            int xx=left+i+shift,yy=top+j;
                            bool seen=xx>=left && xx<=right && yy<=bottom && mask[yy*w+xx]==2;
                            if(seen!=(j<rows.Length && i<sw && rows[j][i]=='#'))off++;
                        }
                        if(off<best){best=off;digit=d;}
                    }
                }
                if(digit>=0)number=number*10+digit;
            }
            for(int i=0;i<tail;i++)mask[queue[i]]=0;
        }
        return number>=1 && number<=10 ? number:1;
    }
    // Bag.Read finds the actual top and scale of the buttons on this frame.
    [ThreadStatic] static uint[] strip;
    public static double Read(uint* px,int pitch,int W,int H,double baseSpeed){
        if(px==null || W<38 || H<38 || pitch<W)return baseSpeed;
        double size=Bag.Span>0 ? Bag.Span/220.0 : 1.0;
        double near=Math.Round(size*20)/20;
        if(near>0 && Math.Abs(size/near-1)<0.012)size=near;
        size=Math.Max(0.5, Math.Min(4,size));
        int top=Bag.Top>0 ? 48+Math.Max(0,(int)Math.Round(Bag.Top/size-0.9)-15) : 58;
        int y0=(int)Math.Round(top*size);
        if(y0<0 || y0+(int)Math.Floor(37.5*size)>=H)return baseSpeed;
        if(size==1)return Scan(px+y0*pitch,pitch,W,baseSpeed,0);
        int width=(int)(W/size);
        if(width<38 || width>65536)return baseSpeed;
        if(strip==null || strip.Length<38*width)strip=new uint[38*width];
        fixed(uint* buffer=strip){
            for(int y=0;y<38;y++){
                uint* src=px+(y0+(int)((y+0.5)*size))*pitch;
                for(int x=0;x<width;x++)buffer[y*width+x]=src[(int)((x+0.5)*size)];
            }
            return Scan(buffer,width,width,baseSpeed,16);
        }
    }
    static double Scan(uint* px,int pitch,int W,double baseSpeed,int blur){
        int haste=0,bear=0;
        bool coconut=false,plus=false,oil=false,smoothie=false;
        for(int y=25;y<=26;y++){
            uint* row=px+pitch*y;
            int run=0;
            for(int x=0;x<W && !plus;x++){
                run=Close(row[x],0xeddb4c,blur) ? run+1 : 0;
                if(run>=20)plus=true;
            }
            if(!oil)oil=Matches(row,W,Oil,4+blur);
            if(!smoothie)smoothie=Matches(row,W,Smoothie,4+blur);
            if(bear!=24 && Matches(row,W,BearGummy,8+blur))bear=24;
            if(bear==0)foreach(uint[] face in Bears)if(Matches(row,W,face,8+blur)){bear=4;break;}
        }
        for(int x=0;x<=W-38;x+=38){
            uint* p=px+x;
            if(bear==0 && Face(p,pitch))bear=4;
            if(!Haste(p,pitch))continue;
            if(haste!=0)coconut=true;
            haste=Math.Max(haste,Stack(p,pitch));
        }
        return (baseSpeed+bear+(coconut?10:0))*(1+0.1*haste)*(plus?2:1)*(oil?1.2:1)*(smoothie?1.25:1);
    }
}
