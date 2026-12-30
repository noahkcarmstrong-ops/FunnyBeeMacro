// Funny Bee Macro, GPL-3.0. Port of the embedded detectors in lib/Tokens.ahk.
// Pixel format is BGRA, pitch in pixels. Geometry and limits use thousandths
// of a tile. Keep integer division and the order of operations in sync with C.
public static unsafe class Vision
{
    // Validate once before pinning the decoded tokens.txt. The trainer numbers
    // children after their parents, so forward-only links rule out all cycles.
    public static void Validate(byte[] model)
    {
        if (model == null || model.Length < 4)
            throw new System.IO.InvalidDataException("Missing token model header.");
        int trees=System.BitConverter.ToUInt16(model,0);
        int threshold=System.BitConverter.ToUInt16(model,2);
        if (trees==0 || threshold>100)
            throw new System.IO.InvalidDataException("Bad tree count or threshold.");
        int p=4;
        for (int t=0; t<trees; t++) {
            if (model.Length-p<2)
                throw new System.IO.InvalidDataException("Truncated token tree.");
            int count=System.BitConverter.ToUInt16(model,p);
            p+=2;
            if (count==0 || count>(model.Length-p)/6)
                throw new System.IO.InvalidDataException("Invalid token node count.");
            for (int i=0; i<count; i++,p+=6) {
                if (model[p]==255) {
                    if (model[p+2]<1 || model[p+2]>6)
                        throw new System.IO.InvalidDataException("Unknown token type.");
                } else {
                    int l=System.BitConverter.ToUInt16(model,p+2);
                    int r=System.BitConverter.ToUInt16(model,p+4);
                    if (model[p]>=165 || l<=i || r<=i || l>=count || r>=count)
                        throw new System.IO.InvalidDataException("Invalid token feature or child index.");
                }
            }
        }
        if (p!=model.Length)
            throw new System.IO.InvalidDataException("Unexpected bytes after token model.");
    }

    private static int Sum(int* p, int stride, int l, int t, int r, int b)
    {
        return p[b*stride+r] - p[t*stride+r] - p[b*stride+l] + p[t*stride+l];
    }

    // Four triples (median range, number of lines, interquartile range)
    // in right, left, forward, backward order. cum needs (W/4+1)*(H/4+1) ints.
    public static int edges(uint* px, int pitch, int W, int H, int* cum, int* output, int* g)
    {
        int w = W/4, h = H/4, stride = w+1;
        for (int x=0; x<=w; x++) cum[x] = 0;
        for (int y=0; y<h; y++) {
            int row=0, baseIndex=(y+1)*stride;
            cum[baseIndex] = 0;
            for (int x=0; x<w; x++) {
                int color=(int)px[(y*4+2)*pitch+x*4+2];
                int r=color>>16&255, green=color>>8&255, b=color&255, max=r>b?r:b;
                if (green>max+18 && (green>112 || (green-max)*100>green*42)) row++;
                cum[baseIndex+x+1] = cum[baseIndex-stride+x+1]+row;
            }
        }
        int* list=stackalloc int[24];
        for (int d=0; d<4; d++) {
            int n=0;
            for (int offset=-6000; offset<=6000; offset+=1000) {
                if (d>1 && offset>-2000 && offset<2000) continue;
                if (d<2 && offset>5000) continue;
                int good=-1, tail=0;
                for (int t=0; t<=(d<2?17000:d==2?24000:9000); t+=500) {
                    int side=d==0?t:d==1?-t:offset, ahead=d==2?t:d==3?-t:offset;
                    long z=g[0]+(long)ahead*g[1]/1000, near=z-g[1]/2, far=z+g[1]/2;
                    if (near<2000) break;
                    long l=W/2+(side-500L)*g[4]/z/1000, r=W/2+(side+500L)*g[4]/z/1000;
                    long u=H/2+(g[2]-(ahead+500L)*g[3]/1000)*g[4]/far/1000;
                    long b=H/2+(g[2]-(ahead-500L)*g[3]/1000)*g[4]/near/1000;
                    if (l<0 || r>=W-4 || b>=H-4 || u<60L*H/1009) break;
                    // Stop at the quest panel, HUD, hotbar, side icons and messages.
                    if ((r>0 && l<262 && b>0 && u<515) ||
                        (r>0 && l<310 && b>H-149 && u<H) ||
                        (r>W/2-270 && l<W/2+390 && b>H-109 && u<H) ||
                        (r>W-190 && l<W && b>380 && u<570) ||
                        (r>W-360 && l<W && b>H-79 && u<H)) break;
                    int x0=(int)(l/4), x1=(int)(r/4), y0=(int)(u/4), y1=(int)(b/4);
                    if (x1<x0+2) x1=x0+2;
                    if (y1<y0+1) y1=y0+1;
                    if (x1>w || y1>h) break;
                    int v=Sum(cum,stride,x0,y0,x1,y1);
                    if (v*100>92*(x1-x0)*(y1-y0) && x1-x0>5 && y1-y0>5) {
                        tail=9; // solid green gate
                        break;
                    }
                    if (v*100>13*(x1-x0)*(y1-y0)) { good=t; tail=0; }
                    else tail++;
                }
                if (good>=0 && tail>=(d==3?2:3) && n<24) {
                    int i=n++;
                    while (i>0 && list[i-1]>good) { list[i]=list[i-1]; i--; }
                    list[i]=good;
                }
            }
            output[d*3]=n>0?list[n/2]:0;
            output[d*3+1]=n;
            output[d*3+2]=n>0?list[3*n/4]-list[n/4]:0;
        }
        return 0;
    }

    private static int ColorClass(uint color)
    {
        int r=(int)(color>>16&255), g=(int)(color>>8&255), b=(int)(color&255);
        int max=r>g?r:g, min=r<g?r:g;
        if (b>max) max=b;
        if (b<min) min=b;
        int s=max-min;
        if (g>195 && g>r+45 && g>b+45) return 1;
        if (g>r+18 && g>b+18) return 0;
        if (max<55) return 2;
        if (max<95 && s<40) return 3;
        if (s<26 && max<150) return 4;
        if (s<26 && max<205) return 5;
        if (s<26 && max<236) return 6;
        if (s<20) return 7;
        if (r>125 && g*100>r*62 && b*100<r*62 && r>=g) return 8;
        if (r>150 && g<100 && b<100) return 9;
        if (b>165 && r<130 && b>g+35) return 10;
        if (g>150 && b>150 && r<150) return 12;
        if (r>g+30 && r>b+30) return 13;
        return 11;
    }

    // Each region accumulates 14 colors, edge count and sample count.
    private static void Add(int* stats, int zone, int color, int edge)
    {
        int* p=stats+16*zone;
        p[color]++;
        p[14]+=edge;
        p[15]++;
    }

    private static void Features(uint* px,int pitch,int W,int H,int cx,int cy,int scale,byte* features)
    {
        int* stats=stackalloc int[11*16];
        for (int i=0; i<11*16; i++) stats[i]=0;
        int previous=99;
        for (int v=0; v<24; v++) {
            for (int u=0; u<24; u++) {
                int U=(2*u-23)*75/2, V=(2*v-23)*75/2;
                int x=cx+U*scale/100000, y=cy+V*scale/100000;
                if (x<0) x=0;
                if (x>=W) x=W-1;
                if (y<0) y=0;
                if (y>=H) y=H-1;
                int color=ColorClass(px[y*pitch+x]), edge=u!=0 && color!=previous?1:0;
                previous=color;
                int d=U*U+V*V, au=U<0?-U:U, av=V<0?-V:V;
                if (d<810000) Add(stats,d<32400?0:d<129600?1:d<291600?2:d<518400?3:4,color,edge);
                if (au<160 && av<500) Add(stats,5,color,edge);
                if (au<500 && av<220) Add(stats,6,color,edge);
                if (V< -350 && au<350) Add(stats,7,color,edge);
                if (V>350 && au<350) Add(stats,8,color,edge);
                if (U< -400 && av<350) Add(stats,9,color,edge);
                if (U>400 && av<350) Add(stats,10,color,edge);
            }
        }
        for (int i=0; i<11; i++) {
            int* p=stats+i*16;
            for (int j=0; j<14; j++) features[14*i+j]=(byte)(p[j]*255/p[15]);
            features[154+i]=(byte)(p[14]*255/p[15]);
        }
    }

    // Caller supplies the verified little-endian forest from tokens.txt.
    private static int Classify(byte* model, byte* features, out int score)
    {
        int* sum=stackalloc int[7];
        for (int i=0; i<7; i++) sum[i]=0;
        ushort* header=(ushort*)model;
        int trees=header[0], threshold=header[1];
        ushort* tree=header+2;
        score=0;
        if (trees==0) return 0;
        for (int t=0; t<trees; t++) {
            int count=tree[0], index=0, depth=0;
            byte* nodes=(byte*)(tree+1);
            for (;;) {
                if (index>=count || ++depth>count) return 0;
                byte* node=nodes+index*6;
                if (node[0]==255) {
                    if (node[2]>6) return 0;
                    sum[0]+=node[1];
                    sum[node[2]]+=node[3];
                    break;
                }
                if (node[0]>=165) return 0;
                index=features[node[0]]<=node[1]?*(ushort*)(node+2):*(ushort*)(node+4);
            }
            tree+=1+count*3;
        }
        score=sum[0]*100/(trees*255);
        if (score<threshold) return 0;
        int kind=1;
        for (int i=2; i<7; i++) if (sum[i]>sum[kind]) kind=i;
        return kind;
    }

    // c: 9*(W/4+1)*(H/4+1) ints. output: 80 records of x,y,radius,kind,score
    // in 4px cells. Training mode returns pixel coordinates and 165 bytes/record.
    public static int tok(uint* px,int pitch,int W,int H,int* c,int* output,int* g,int* lim,
                          byte* model,int mode,byte* fout)
    {
        if (W<4 || H<4 || g[1]==0 || g[4]==0 || (mode==0?model==null:fout==null)) return 0;
        int w=W/4,h=H/4,S=w+1,P=(h+1)*S,n=0,m=0;
        int* I=c;
        int* J=c+P;
        int* O=c+2*P;
        int* Fl=c+3*P;
        int* L=c+4*P;
        for (int x=0; x<=w; x++) I[x]=J[x]=O[x]=Fl[x]=0;
        for (int y=0; y<h; y++) {
            int a=0,b=0,d=0,e=0,q=(y+1)*S;
            I[q]=J[q]=O[q]=Fl[q]=0;
            for (int x=0; x<w; x++) {
                int v=(int)px[(y*4+2)*pitch+x*4+2];
                int R=v>>16&255,G=v>>8&255,B=v&255,mx=R>G?R:G,mn=R<G?R:G;
                if (B>mx) mx=B;
                if (B<mn) mn=B;
                bool grass=G>R+18 && G>B+18 && !(G>195 && G>R+45 && G>B+45);
                bool white=mn>205 && mx-mn<40, pale=mx>205 && mn>125 && !white;
                bool red=R>165 && G<95 && B<95, blue=B>175 && R<115 && B>G+50;
                if (grass) a++;
                if (white||pale) b++;
                if (!(grass||white||pale||red||blue)) d++;
                if (red||blue||pale||white) e++;
                int pos=q+x+1;
                I[pos]=I[pos-S]+a;
                J[pos]=J[pos-S]+b;
                O[pos]=O[pos-S]+d;
                Fl[pos]=Fl[pos-S]+e;
            }
        }
        // Find contrasting patches surrounded by grass and flowers.
        for (int y=h*8/100; y<h*92/100; y++) {
            long den=g[3]+(y*4+2-H/2)*1000L*g[1]/g[4];
            if (den<200) continue;
            long z=(g[5]-700)*1000L/den;
            if (z>32000 || z<3000) continue;
            int t=(int)(g[4]*25L/z);
            int ah=(int)((z-(long)(g[5]-700)*g[3]/1000)*1000/g[1])-lim[4];
            if (ah<lim[2] || ah>lim[3]) continue;
            int r=(30*t+5000)/10000,nn=(16*t+5000)/10000,b=(46*t+5000)/10000,q=150*t/10000;
            if (r<2) r=2;
            if (nn<1) nn=1;
            if (b<3) b=3;
            if (y-b<0 || y+b+1>h) continue;
            if (q>y) q=y;
            if (q>h-y-1) q=h-y-1;
            int a1=(2*r+1)*(2*r+1),a2=(2*nn+1)*(2*b-1),a3=(2*b+1)*(2*b+1);
            for (int x=b; x<w-b-1; x++) {
                if (x*4<=W*13/100 || x*4>=W*93/100) continue;
                long sd=(x*4+2-W/2)*z*1000/g[4];
                if (sd<lim[0] || sd>lim[1] || (sd>-900 && sd<900 && ah>-900 && ah<1500)) continue;
                int d1=Sum(O,S,x-r,y-r,x+r+1,y+r+1)*1000/a1;
                int d2=Sum(O,S,x-nn,y-b+1,x+nn+1,y+b)*1000/a2-50;
                int gr=Sum(I,S,x-b,y-b,x+b+1,y+b+1)*1000/a3+Sum(J,S,x-b,y-b,x+b+1,y+b+1)*1000/a3;
                int sc=d1>d2?d1:d2;
                if (gr<100 && d1>200 && sc<720-gr) sc=720-gr;
                if (sc<=620) continue;
                int xl=x-q<0?0:x-q,xr=x+q+1>w?w:x+q+1,ar=(2*q+1)*(xr-xl);
                int f=Sum(Fl,S,xl,y-q,xr,y+q+1)*100/ar, i=Sum(I,S,xl,y-q,xr,y+q+1)*100/ar;
                if (f<=17 || i<=10 || f+i<=52 || m>=P) continue;
                int* entry=L+4*m++;
                entry[0]=sc; entry[1]=x; entry[2]=y; entry[3]=t;
            }
        }
        byte* features=stackalloc byte[165];
        for (int k=0; k<70; k++) {
            int best=-1,bs=0;
            for (int i=0; i<m; i++) {
                if (L[i*4]>bs) { bs=L[i*4]; best=i; }
            }
            if (best<0) break;
            int X=L[best*4+1],Y=L[best*4+2],t=L[best*4+3];
            int rr=(int)((62*t/100)*(long)(62*t/100)/10000),j=0;
            for (int i=0; i<m; i++) {
                int dx=L[i*4+1]-X, dy=L[i*4+2]-Y;
                if (dx*dx+dy*dy<=rr) continue;
                if (j!=i) {
                    for (int a=0; a<4; a++) L[j*4+a]=L[i*4+a];
                }
                j++;
            }
            m=j;
            int cx=X*4+2,cy=Y*4+2,T=t*4;
            Features(px,pitch,W,H,cx,cy,T,features);
            int* result=output+5*n;
            if (mode!=0) {
                for (int i=0; i<165; i++) fout[n*165+i]=features[i];
                result[0]=cx; result[1]=cy; result[2]=T; result[3]=0; result[4]=bs;
            } else {
                int score;
                int kind=Classify(model,features,out score);
                if (kind==0) continue;
                result[0]=X; result[1]=Y; result[2]=(36*t+5000)/10000; result[3]=kind; result[4]=score;
            }
            n++;
        }
        return n;
    }
}
