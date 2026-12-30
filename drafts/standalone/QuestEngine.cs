// GPL-3.0. Local quest list reader and field scoring from lib/Quest.ahk.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Text.RegularExpressions;
using System.Collections;

public partial class QuestEngine {
    public string Status { get; private set; }
    public bool Club;
    int bees;
    class Entry {
        public string Title, Complete;
        public List<string> Tasks = new List<string>();
    }
    class Row { public string Text; public double X,Y; }
    static object Prop(object o,string field){return o.GetType().GetProperty(field).GetValue(o);}
    static List<Row> Rows(Bitmap bmp) {
        var rows=new List<Row>();
        foreach(var line in (IEnumerable)Prop(Recognize(bmp),"Lines")){
            foreach(var word in (IEnumerable)Prop(line,"Words")){
                object box=Prop(word,"BoundingRect");
                rows.Add(new Row{Text=(string)Prop(word,"Text"),X=Convert.ToDouble(Prop(box,"X"))/3,
                    Y=(Convert.ToDouble(Prop(box,"Y"))+Convert.ToDouble(Prop(box,"Height"))/2)/3});
            }
        }
        var lines=new List<Row>();
        while(rows.Count>0){
            double y=rows.Min(r=>r.Y);
            var same=rows.Where(r=>r.Y-y<=6).OrderBy(r=>r.X).ToList();
            lines.Add(new Row{Text=string.Join(" ",same.Select(r=>r.Text)),Y=y});
            rows.RemoveAll(r=>r.Y-y<=6);
        }
        return lines;
    }
    static bool Has(string s,string pattern){return Regex.IsMatch(s,pattern,RegexOptions.IgnoreCase);}
    static List<Entry> Parse(List<Row> lines){
        var list=new List<Entry>();
        Entry current=null;
        double last=-99;
        foreach(var line in lines){
            string s=Regex.Replace(line.Text.Trim(),@"\s+[xX*:]+$","").Trim();
            s=Regex.Replace(s,@"^([^A-Za-z0-9(]+|[A-Za-z@&]{1,2}[^A-Za-z\s]*)\s+(?=[A-Z])","");
            if(s.Length<2)continue;
            bool task=Has(s,@"^(Collect|Defeat|Catch|Use|Get|Feed|Craft|Find|Convert|Make|Gather|Plant|Harvest|Complete|Raise|Earn|Donate|Hatch|Pop|Talk|Admire|Gander|Reach|Obtain|Discover|Chase|Match|Spawn|Summon|Open|Deliver|Share|Equip|Purchase|Buy|Activate|Check|Put|Give|Ask|Capture|Play|Stick|Dig)\b");
            if(current!=null && Has(s,@"^Complete\W+Talk to\b"))current.Complete=s;
            else if(current!=null && current.Complete==null && current.Tasks.Count>0 && line.Y-last<17 && !task && !Has(current.Tasks.Last(),@"\d\s*[/%%]"))
                current.Tasks[current.Tasks.Count-1]+=" "+s;
            else if(task || Has(s,@"\d\s*[/%%]|\bpollen (from|of)\b")){
                if(current!=null && current.Complete==null)current.Tasks.Add(s);
            } else if(Regex.Replace(s,"[^A-Za-z]","").Length>=4){
                current=new Entry { Title=s };list.Add(current);
            }
            last=line.Y;
        }
        return list.Where(q=>q.Complete!=null || q.Tasks.Count>0).ToList();
    }
    static double Scale(){return Bag.Span>0 ? Math.Max(0.5, Math.Min(4, Math.Round(Bag.Span/11.0)/20)):1;}
    static List<Entry> Read(Bitmap frame){
        double scale=Scale();
        int x=(int)(13*scale),y=(int)(156*scale)+Math.Max(0,(Bag.Top>0?Bag.Top:26)-(int)(16*scale));
        int w=(int)(243*scale),h=Math.Min((int)(700*scale),frame.Height-y-(int)(130*scale));
        if(h<20 || frame.Width<x+w)return new List<Entry>();
        using(var panel=new Bitmap(729,(int)(3*h/scale))){
            using(var g=Graphics.FromImage(panel)){
                g.InterpolationMode=InterpolationMode.HighQualityBicubic;
                g.DrawImage(frame,new Rectangle(0,0,panel.Width,panel.Height),new Rectangle(x,y,w,h),GraphicsUnit.Pixel);
            }
            return Parse(Rows(panel));
        }
    }
    public string[] ReadTitles(Bitmap frame){
        return Read(frame).Select(q=>q.Title).Distinct().ToArray();
    }
    static bool Done(string text){
        Match m=Regex.Match(text,@"([\d.,]+)\s*/\s*([\d.,]+)");
        long a,b;
        return Has(text,@"\b100\s*%") || (m.Success && long.TryParse(Regex.Replace(m.Groups[1].Value,@"\D",""),out a)
            && long.TryParse(Regex.Replace(m.Groups[2].Value,@"\D",""),out b) && b>0 && a>=b);
    }
    static readonly string[] Fields={"Sunflower","Dandelion","Mushroom","Blue Flower","Clover","Strawberry","Spider","Bamboo","Pineapple","Stump","Cactus","Pumpkin","Pine Tree","Rose","Mountain Top","Coconut","Pepper"};
    static readonly int[] Gates={0,0,0,0,0,5,5,5,10,10,15,15,15,15,25,35,35};
    static readonly string[] Colors={"Red","Blue","White"};
    static readonly string[][] Ranking={
        new[]{"Pepper","Rose","Mountain Top","Strawberry","Cactus","Mushroom"},
        new[]{"Stump","Pine Tree","Mountain Top","Bamboo","Cactus","Blue Flower"},
        new[]{"Coconut","Spider","Pineapple","Pumpkin","Dandelion","Sunflower"}};
    static readonly double[][] Yield={
        new[]{2.55,2.08,1.5,1.4,1.2,0.78},new[]{2.27,2.08,1.5,1.39,1.2,0.77},new[]{2.63,2.0,1.89,1.62,0.98,0.76}};
    static readonly string[] Petals={"White:Spider|Dandelion|Coconut","Pink:Strawberry|Mountain Top","Red:Strawberry|Mushroom|Rose","Blue:Blue Flower|Bamboo|Pine Tree|Stump","Cyan:Stump|Bamboo|Blue Flower","Black:Cactus","Violet:Clover","Green:Clover","Scarlet:Pepper|Rose","Yellow:Sunflower","Gray:Pumpkin|Spider","M[ae]rigold:Stump"};
    static readonly string[] Mobs={"Ladybug:Strawberry|Mushroom|Clover","Rhino:Clover|Blue Flower|Bamboo|Pineapple","Spider:Spider","Mantis:Pineapple|Pine Tree","Scorpion:Rose","Werewol:Cactus|Pumpkin|Pine Tree","Mondo:Mountain Top","mob|monster|bug:Clover|Strawberry|Mushroom|Blue Flower|Bamboo|Pineapple"};
    bool Allowed(string name){int i=Array.IndexOf(Fields,name);return i>=0 && Gates[i]<=bees;}
    static double Rank(string[] table,string text,string field){
        foreach(string item in table){
            var pair=item.Split(':');
            if(!Has(text,pair[0]))continue;
            int rank=Array.IndexOf(pair[1].Split('|'),field);
            return rank==0 ? 1:rank>0 ? 0.7:0;
        }
        return 0;
    }
    double Score(string raw,string field,string fallback){
        string s=Regex.Replace(raw,@"\s+"," ");
        if(Done(s) || Has(s,@"^(Feed|Use|Craft|Donate|Plant|Hatch|Give|Buy|Spend|Equip|Purchase|Raise|Deliver|Talk|Complete)\b|\b(ants?|nectar|planter|sprout|puffshroom|fireflies)\b|\bwith (the|a|an|your)\b"))return 0;
        if(Has(s,"^Defeat") || Has(s,"tokens from") && !Has(s,"Field|Forest|Patch"))return Rank(Mobs,s,field);
        if(!Has(s,"pollen|goo|petal|bloom|token|honey|leaves|flames|bubbles|berries|seed|pineapple|^Convert"))return 0;
        foreach(string name in Fields)if(Has(s,@"\b"+name+@"\b"))return field==name ? 1:0;
        if(Has(s,"petal|bloom"))return Rank(Petals,s,field);
        if(Has(s,"Blueberr"))return field=="Blue Flower"?1:0;
        if(Has(s,"Strawberr"))return field=="Strawberry"?1:0;
        for(int i=0;i<Colors.Length;i++){
            if(!Has(s,@"\b"+Colors[i]+@"\b"))continue;
            int j=Array.IndexOf(Ranking[i],field);
            if(j<0)return 0;
            int first=Array.FindIndex(Ranking[i],Allowed);
            return first<0?0:Yield[i][j]/Yield[i][first];
        }
        return field==fallback?0.45:0.3;
    }
    List<Entry> Selected(Bitmap frame,string title,string fallback){
        if(string.IsNullOrWhiteSpace(title)||title=="Off")return new List<Entry>();
        var list=Read(frame);
        if(title=="All of them")return list;
        if(title=="Fastest one")return list.Where(q=>q.Complete!=null || q.Tasks.Any(t=>Fields.Any(f=>Allowed(f)&&Score(t,f,fallback)>0)))
            .OrderBy(q=>q.Complete!=null?0:q.Tasks.Count(t=>!Done(t))).Take(1).ToList();
        return list.Where(q=>string.Equals(q.Title,title,StringComparison.OrdinalIgnoreCase)).ToList();
    }
    public string PickField(Bitmap frame,string title,string fallback,int bees){
        this.bees=bees;
        var selected=Selected(frame,title,fallback);
        var tasks=selected.Where(q=>q.Complete==null).SelectMany(q=>q.Tasks).Where(t=>!Done(t)).ToList();
        string best=fallback;
        double high=0;
        foreach(string f in Fields.Where(Allowed)){
            double score=tasks.Sum(t=>Score(t,f,fallback));
            if(score>high || (score==high && f==fallback)){high=score;best=f;}
        }
        Status=selected.Count==0?"No matching quest visible":high>0?"Quest field: "+best:
            selected.All(q=>q.Complete!=null)?"Quest ready to claim":"No matching field task";
        return best;
    }
}
