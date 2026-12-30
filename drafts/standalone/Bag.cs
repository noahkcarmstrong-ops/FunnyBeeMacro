// Funny Bee Macro, GPL-3.0. See lib/See.ahk FindBar and FunnyBeeMacro.ahk PollenPct.
using System;

public static unsafe class Bag
{
    public static int Top, Span;
    static readonly int[] Thresholds = {175,185,195,165,205,155,215};

    // BGRA, pitch in pixels. Never reuse a bar from a previous frame.
    public static double Read(uint* px, int pitch, int W, int H)
    {
        Top=Span=0;
        if (px == null || W < 200 || H < 60 || pitch < W) return -1;
        W &= ~1;
        H = Math.Min(H,200);
        foreach (int threshold in Thresholds)
        {
            int rows = 0, top = 0, left = 0, right = 0;
            for (int y = 2; y < H; y++)
            {
                int l, r;
                if (!FindRow(px+(long)y*pitch,W,threshold,out l,out r))
                {
                    if (rows != 0) break;
                    continue;
                }
                if (rows == 0) top = y;
                rows++;
                if (rows == 1 || rows == 4) { left = l; right = r; }
                if (rows == 4) break;
            }
            if (rows < 2 || top+2 >= H) continue;
            Top=top; Span=right-left;
            uint* bar = px+(long)(top+2)*pitch;
            int filled = 0;
            for (int x = left+2; x < right-2; x++)
            {
                int rgb = (int)bar[x], r = rgb>>16 & 255, g = rgb>>8 & 255, b = rgb & 255;
                if (Math.Max(Math.Max(r,g),b)-Math.Min(Math.Min(r,g),b)>40) filled++;
            }
            return Math.Round(100.0*filled/(right-left-4),1,MidpointRounding.AwayFromZero);
        }
        return -1;
    }

    // Two dark runs enclosed in light frames. Both boxes must fit the same UI scale.
    static bool FindRow(uint* row, int width, int threshold, out int left, out int right)
    {
        left = right = -1;
        int start = 0, lit = 0, previousLight = 0;
        int dark = -1, end = 0, prefix = 0, honey = -1, honeyWidth = 0, honeyPrefix = 0;
        for (int x = 0; x <= width; x++)
        {
            int next = -1;
            if (x < width)
            {
                int c = (int)row[x];
                next = (c>>16 & 255)>=threshold && (c>>8 & 255)>=threshold && (c & 255)>=threshold ? 1 : 0;
            }
            if (x == 0) lit = next;
            if (next == lit) continue;
            int len = x-start;
            if (lit == 0)
            {
                dark = start; end = x; prefix = previousLight;
            }
            else
            {
                if (dark >= 0)
                {
                    int n = end-dark, u = n*1000/220;
                    int tol = 1600+1200*u/1000;
                    if (u >= 600 && u <= 4200 && len*2000 >= 3*u &&
                        prefix*1000 >= 20*u && Math.Abs(dark*1000-width*500-59*u) <= tol &&
                        Math.Abs(end*1000-width*500-279*u) <= tol &&
                        honey >= 0 && honeyPrefix*1000 >= 15*u &&
                        Math.Abs(honeyWidth*1000-221*u)*2 <= tol*3 &&
                        Math.Abs(honey*1000-width*500+241*u)*2 <= tol*3)
                    {
                        left = dark; right = end;
                        return true;
                    }
                    if (n > 120) { honey = dark; honeyWidth = n; honeyPrefix = prefix; }
                }
                previousLight = len;
            }
            lit = next; start = x;
        }
        return false;
    }
}
