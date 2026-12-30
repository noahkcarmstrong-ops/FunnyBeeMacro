// Funny Bee Macro, GPL-3.0. Local Windows OCR without a Windows SDK dependency.
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Reflection;
using System.Linq;
using System.Threading.Tasks;
using System.Collections.Generic;

public partial class QuestEngine {
    static Type Win(string name) {
        return Type.GetType("Windows."+name+", Windows, ContentType=WindowsRuntime",true);
    }
    [ThreadStatic] static object engine;
    static object Recognize(Bitmap bitmap) {
        Type ocr=Win("Media.Ocr.OcrEngine");
        if(engine==null) {
            Type lang=Win("Globalization.Language");
            engine=ocr.GetMethod("TryCreateFromLanguage").Invoke(null,new[]{Activator.CreateInstance(lang,"en-US")})
                ?? ocr.GetMethod("TryCreateFromUserProfileLanguages").Invoke(null,null);
            if(engine==null)throw new InvalidOperationException("Install a Windows OCR language.");
        }
        var rect=new Rectangle(0,0,bitmap.Width,bitmap.Height);
        byte[] pixels=new byte[rect.Width*rect.Height*4];
        var data=bitmap.LockBits(rect,ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
        try {
            for(int y=0;y<rect.Height;y++)Marshal.Copy(data.Scan0+y*data.Stride,pixels,y*rect.Width*4,rect.Width*4);
        } finally {bitmap.UnlockBits(data);}
        Type writer=Win("Storage.Streams.DataWriter");
        object buffer;
        using(var output=(IDisposable)Activator.CreateInstance(writer)) {
            writer.GetMethod("WriteBytes").Invoke(output,new object[]{pixels});
            buffer=writer.GetMethod("DetachBuffer").Invoke(output,null);
        }
        var image=Win("Graphics.Imaging.SoftwareBitmap").GetMethods().First(m=>m.Name=="CreateCopyFromBuffer" && m.GetParameters().Length==5);
        using(var soft=(IDisposable)image.Invoke(null,new object[]{buffer,Enum.Parse(Win("Graphics.Imaging.BitmapPixelFormat"),"Bgra8"),rect.Width,rect.Height,Enum.Parse(Win("Graphics.Imaging.BitmapAlphaMode"),"Ignore")})){
            var op=ocr.GetMethod("RecognizeAsync").Invoke(engine,new object[]{soft});
            var extensions=Assembly.Load("System.Runtime.WindowsRuntime, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089").GetType("System.WindowsRuntimeSystemExtensions");
            var asTask=extensions.GetMethods().First(m=>m.Name=="AsTask" && m.GetParameters().Length==1 && m.GetParameters()[0].ParameterType.Name=="IAsyncOperation`1");
            var task=(Task)asTask.MakeGenericMethod(Win("Media.Ocr.OcrResult")).Invoke(null,new[]{op});
            if(!task.Wait(4000))throw new TimeoutException("OCR timed out.");
            return task.GetType().GetProperty("Result").GetValue(task);
        }
    }
    public static string Text(Bitmap bmp) {
        var result=Recognize(bmp);
        return (string)Win("Media.Ocr.OcrResult").GetProperty("Text").GetValue(result);
    }
}
