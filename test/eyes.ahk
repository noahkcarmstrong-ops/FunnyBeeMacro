; Pretends to be the token AI: reads the true spots from the pretend game, with small errors and 12 % misses.
#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
mapH := DllCall("OpenFileMapping", "uint", 0xF001F, "int", 0, "str", A_Args[1], "ptr")
Mem := DllCall("MapViewOfFile", "ptr", mapH, "uint", 0xF001F, "uint", 0, "uint", 0, "uptr", 0, "ptr")
ready := DllCall("OpenEvent", "uint", 0x1F0003, "int", 0, "str", A_Args[1] "e", "ptr")
NumPut("int", 1, Mem, 40)
Bgr(i) => (c := NumGet(Mem, 4096 + i * 4, "uint"), (c & 255) << 16 | c & 0xFF00 | (c >> 16 & 255))
loop {
    if DllCall("WaitForSingleObject", "ptr", ready, "uint", 4000)
        ProcessExist(A_Args[2]) || ExitApp()
    if (NumGet(Mem, "int") != 1)
        continue
    n := Bgr(0) - 0xABC000, k := 0
    if (n < 0 || n > 200)
        n := 0
    loop n // 5 {
        i := (A_Index - 1) * 5
        if (Random() < 0.12)
            continue
        NumPut("int", (Bgr(i+1) + Random(-2, 2)) * 16, "int", (Bgr(i+2) + Random(-2, 2)) * 16, "int", Bgr(i+3) * 16, "int", Bgr(i+4) * 16, "int", Mod(Bgr(i+5), 14), "int", Random(550, 950), Mem, 64 + k * 24), k++
    }
    Sleep 20
    NumPut("int", k, "float", 30, Mem, 16), NumPut("int", 2, Mem, 0)
}
