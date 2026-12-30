; Eyes for the field: finds tokens and measures how far the edges of the field are. The scans run as
; compiled C so a look takes a few milliseconds. The source is at the bottom of this file (gcc -O2, 64-bit).
global ScanCode := 0, EdgeCode := 0
global Tilt := 20, Geo := Buffer(24, 0), Lens := {}
LoadCode(text) {
    size := 0
    DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", 0, "uint*", &size, "ptr", 0, "ptr", 0)
    code := DllCall("GlobalAlloc", "uint", 0, "ptr", size, "ptr")
    DllCall("crypt32\CryptStringToBinary", "str", text, "uint", 0, "uint", 1, "ptr", code, "uint*", &size, "ptr", 0, "ptr", 0)
    DllCall("VirtualProtect", "ptr", code, "ptr", size, "uint", 0x40, "uint*", 0)
    return code
}
LoadTokenCode() {
    global ScanCode, EdgeCode
    text := ""
    text .= "QVeJ0EmJz0FWQVVBVFVXVlNIgeyoAAAARImEJAABAACLvCQAAQAARYnIhf+NVwMPSdfB+gJFhcmJ1UGNUQNBD0nRwfoCideJVCQYjVUBRI1PAU"
    text .= "QPr8pFhcl+TEiLjCQQAQAAR41Uyf9MjVkET40Uk0yJ00gpy4PjBHQWSIu8JBABAABMidnHBwAAAABNOdp0FscBAAAAAEiDwQjHQfwAAAAASTnK"
    text .= "depNY8lMi6QkEAEAAESNLIUAAAAARTH2So08jQAAAAABwEiJfCQgQYP4Aw+OeAcAAIlUJBCJRCQwTIm8JPAAAABEiYQkCAEAAESJbCQcTYnlZi"
    text .= "4PH4QAAAAAAESLZCQwMclFMdJFieMPHwBBg8IBg7wkAAEAAAMPjk4FAABIi7wk8AAAAEljw0UxyTHbRIkUJE2J70iNNIdIY8FEiVwkCE2NZIUA"
    text .= "i0QkEAHBSGPBiUwkDEmNfIUA6Y4AAAAPH4AAAAAARI1YLUQ52Q+P+wAAAESNWBJEOdkPjs4BAABEjWoSRTHbRDnpfzqD+E4Phz4BAABEOcBBuw"
    text .= "cAAABBD0/AOdAPT8JBKcJBg/oXfxZFMds9zQAAAEEPn8NBg8MCZg8fRAAAMcBFOd4PlMBIg8YQAcNDi0SMBAHYQolEjwRJg8EBRDnND46RAQAA"
    text .= "i1YIidAPts4PttLB6BBBicpBicgPtsA5yEQPTdBBOdJED0zSgfnDAAAAD4dJ////RI1YEkQ52X4MRI1qEkUx20Q56X+Ug/hOD4f7AAAAQbsBAA"
    text .= "AAQYP6Vw+Oe////0Q5wEEPT8A50A9PwkUx20EpwkGD+hhBD5zDQYPDB+lY////RI1qLUG7BQAAAEQ56Q+PRf///0SNWBJEOdkPjngDAABEjWoS"
    text .= "RTHbQTnND4wo////g/hOdqhEOcB8FmvKZEG7BAAAAERr6DJEOekPjAj///9BuwEAAABBg/pXD474/v//g/hUdhZEjVoaRDnYfg1EjVr8RTnYD4"
    text .= "1VAwAARDnAQbsHAAAAQQ9PwDnQD0/CQSnCQYP6Fw+Pvv7//0G7AwAAAD3NAAAAD4+t/v//PYoAAABBuwgAAAC4AgAAAEQPT9jplP7//w8fQABF"
    text .= "a+hkRGvYRkU53Q+Od////+lX////ZpCD+E4Phs8CAAA5yA+NSf///0G7AQAAAEGD+lcPj2T////pUv7//2YuDx+EAAAAAABEixQkRItcJAhNif"
    text .= "2LTCQMi0QkHEEBw0Q5VCQYD49u/f//SItEJCBBg8YBSQHFQYP+CQ+FSP3//4tUJBBEi4QkCAEAAEFryGRFaciEAwAASGPBSGnAwyLngUjB6CAB"
    text .= "yMH5H8H4CynIicFJY8FIacDDIueBSMHoIEQByEHB+R/B+AtEKciJRCQ4iceLhCQAAQAAwegfA4QkAAEAANH499iJRCRYRInAwegfRAHARI0EjQ"
    text .= "AAAADR+E1jwPfYSJhJAcA5+Q+NFAcAAMdEJAgAAAAAx0QkMAAAAABMiQQkTYnGQYnJQYnIiWwkDItsJDiJVCQ86coAAABp0FQGAAC+XwAAAEhj"
    text .= "wonTSGnAH4XrUcH7H0jB+CUp2AWIEwAASGPYwfgfSGnbrYvbaEjB+ywpw0GJ3EGNWQGB+l/jFgB+c0i4z/dT46WbxCBID6/PSIu8JCgBAABI9+"
    text .= "lIwfk/SMH6B0gp0UqNBClIacDoAwAASJlJ9/tIY1cQSInHSIuEJCgBAABIKddIY0AISIl8JChIOfh/H0iLhCQoAQAASGNADEg5+A+NlgEAAGYu"
    text .= "Dx+EAAAAAABIgwQkBEGJ2TnrD4Q7AQAASIuEJCABAABBjVkBSGNIDExjWARMY1AQSIsEJEkPr8NIacDoAwAASJlJ9/pIjTQISIH+xwAAAH63SI"
    text .= "uEJCABAABIY3gUSGnH6AMAAEiZSPf+SYnFSI2ASPT//0g9SHEAAHeNS40EkotcJAhIjQSASJlJ9/2JRCQcSYnChdsPhbP+//9p0BAOAAC+PgAA"
    text .= "AEhjwonTSGnAH4XrUcH7H0jB+CUp2AWIEwAASGPYwfgfSGnbrYvbaEjB+ywpw0GJ3Omu/v//Dx9EAACD+E4Phob7//9EjVoaRDnYD455+///6c"
    text .= "j8//8PH0QAAEG7AQAAAEGD+lcPj7P8///pi/v//w8fAEVr6GREa9hYRTndD4+a/P//a8gtQbsGAAAAQTnND47q+///6WD7//8PH4QAAAAAAItE"
    text .= "JBABwekV/f//g3wkCAFEicGLVCQ8TYnwi2wkDHQUi0QkOMdEJAgBAAAAOcEPjLT9//+LRCQwSIHEqAAAAFteX11BXEFdQV5BX8NBD6/yx0QkEA"
    text .= "IAAACNBPbB4AI9X+MWAH4rSGPQwfgfSGnSH4XrUUjB+iUpwo2CiBMAALpZF7fRSA+vwkjB6C1IiUQkEGmEJAABAACJAAAAQY1ZAUhjyMH4H0hp"
    text .= "ydNNYhBIwfkoKcFphCQAAQAAigMAAEhj0MH4H0hp0tNNYhBIwfooKcKJVCRAOdEPjeT9//+LfCQQi0QkWEGNWQGJyot0JDxEKeJEiUQkXESNHI"
    text .= "iNBDuJbCRoD6/GTIl0JGCJXCRsRI08EESJyCn4D6/GRI0UEEKNBA+LfCRATIlsJECJRCQ0ZpBEOeF4e0GNBAw5RCQMfnGLRCQQQTnBfGiLdCQY"
    text .= "OXQkNH1eSIt0JEBJY8NID6/GSIu0JCABAABMY0YQSIu0JCgBAABIacDoAwAASJlJ9/hIYxZIOcJ/KkhjVgRIOcJ8IUgFgwMAAEg9BgcAAHdcSI"
    text .= "tEJChIBYMDAABIPe4KAAB3SYPBAUGDwwRBg8cBQYPCATn5D4Vp////RItEJFyLbCRoTIt0JGCLXCRs6eL8//9Ii3wkIEGDxgFJAfxBg/4JD4Vo"
    text .= "+P//6Vv7//+LRCQQQ41UJAFNY+9JY+pBjRwSTI1EJHCNdAABQY0EF0hj2w+v8kiLlCQQAQAASJhMjbQklAAAAEgpw0kpxUgpxUiNFIKJdCRISI"
    text .= "t0JCBmDx+EAAAAAACLAisEmkmDwARCKwSqAwSqSAHyQYlA/E05xnXka0QkcGSLdCRIiUQkUInDa8YOOcMPjyr///9rhCSAAAAAZESLdCR4mff+"
    text .= "icVrhCSEAAAAZJn3/kGJwGtEJHRkmff+icOLRCR8iUQkTGuEJIgAAABkmff+i1QkCEGJxYuEJJAAAACJRCRUhdJ0YIP9Qw+P5gAAAEGD+Cx/No"
    text .= "P7JQ+Ov/7//0KNRC0Ag/gPD46x/v//Ro0EK0EB6EGD+E8PjqD+//9Bg+gZuwMAAADpsgAAAEEB2EGD+EUPjoX+//9Bg+gZuwIAAADplwAAAIP9"
    text .= "Mw+PLQIAAEFrxmSZ9/6JRCRIa0QkTGSZ9/6JRCRMa0QkVGSZ9/6LVCRMQYnGi0QkSAHQRAHwQYP4FX4ZQQHAQQHYQYP4PX4Ng/pPfwi7AgAAAO"
    text .= "tBkIP7HQ+OgQEAAEKNVC0Ag/oND45SAQAAQQHdRY1ELQBDjRQwg/pHD449AQAAuwMAAADrDQ8fRAAAi1wkCESNReeLRCRQmff+jRSFAAAAACnQ"
    text .= "Qo0sgItEJDCFwA+OhAAAAItEJBxMi4QkGAEAAIlcJEgx9o0EwI0UhYgTAABIY8LB+h9IacCti9toSMH4LCnQRGvoGkRr8BZBiwCJy0GLUAQpwy"
    text .= "nID0jDRInLKdNEKcqNBIAPSNMBwEQ56H0KjQSSAcBEOfB8T4tEJDCDxgFJg8AUOcZ1woN8JDBPi1wkSA+PPP3//4t0JDBIi5QkGAEAAI0EtkiY"
    text .= "SI0EgokIRIlIBESJYAiJWAyJaBCNRgGJRCQw6Qv9//+NFLZMi4QkGAEAAItcJEhIY9JIjQSVEAAAAEkBwEE5KA+N5fz//0iLtCQYAQAAiQyWRI"
    text .= "lMBvREiWQG+IlcBvxBiSjpxPz//8dEJDAAAAAA6Sf7//+D+zsPj4cAAABEjQQDQYP4Uw+OoPz//4P4Nn8s6Zb8//9EjQQDQYP4Uw+OiPz//4P4"
    text .= "Ng+Of/z//4N8JEgXfwmD+wgPjm/8//9EAfOD+wgPjmP8//+DfCRMUQ+PWPz//0GNQPSDfCRIGLsFAAAARA9MwOlh/v//RYnouwEAAABBwegfRQ"
    text .= "HoQdH4QQHo6Uf+//9Bidi7BAAAAOk6/v//"
    ScanCode := LoadCode(text), text := ""
    text .= "QVdEichBVkFVQVRVV4nXVlNBjVgDSIHs6AAAAEWFwEEPSdiDwANIiYwkMAEAAEyLrCRQAQAARImEJEABAABMi7wkYAEAAMH7AkWFyUSJjCRIAQAAQQ9J"
    text .= "wcH4AkGJxo1DAYlEJBxJY8FIiUQkSEGD+P18T4naQcdFAAAAAAC4AQAAAIPiAYP7AXw4hdJ0GkHHRIUAAAAAALgCAAAAg/sCfCEPH4AAAAAAQcdEhQAA"
    text .= "AAAAQcdEhQQAAAAASIPAAjnDfeaDvCRIAQAAAw+O7gAAAEhjRCQcTIm8JGABAABFMeQx7USNBL0AAAAAAf9IweACRInCSIkEJE2NXAUASIuEJDABAAAP"
    text .= "H0AAi3QkHIPFAUljzEHHAwAAAABBAfSDvCRAAQAAA35+TGPHTY18jQAxyYlsJAhOjRSAMfZJicjrHZCDxgFDi0yHBEmDwhAB8UOJTIMESYPAAUQ5w35E"
    text .= "QYtKCEGJyQ+27Q+2yUHB6RBFD7bJQTnJQQ9NyUSNSRJBOel9woP9cHe6QYnpa+0qQSnJMclFa8lkQTnpD5/BAc7rpJCLbCQISIs0JAHXSQHzRDn1D4xS"
    text .= "////TIu8JGABAACLjCRAAQAAx0QkDAAAAABJvs/3U+Olm8QgTIm8JGABAABNie9Mi6wkYAEAAMHpHwOMJEABAADR+UhjwUiJBCSLhCRIAQAAwegfA4Qk"
    text .= "SAEAANH4SJhIiUQkeEiLRCRISYnAScHgBEkpwEi4wwDNWMIi54FJweACSffojYHy/v//gcGGAQAASJhIiUQkMEhjwUiLjCRYAQAASIlEJFCLhCRAAQAA"
    text .= "TAHCScH4P0jB+gmD6ARMKcJImEiJVCQoSIlEJBCLhCRIAQAAg+gESJhIiUQkIIuEJEABAAAtvgAAAEiYSIlEJDiLRCQMRTHbx0QkCJDo//+D+ANBD5XD"
    text .= "QYPDAoP4AUEPn8Ix2w8fAItEJAg9Mfj//w+MKQQAAEWE0g+EIAQAAD3PBwAAD449BQAAi4QkSAEAAMdEJBgAAAAAMf/HRCRg/////0yLZCR4LZUAAACJ"
    text .= "XCRkSJhIiUwkaEiJRCRAi4QkSAEAAESIVCRzg+htRIlcJHRImEiJRCRY6SUBAABmkEhjhCRAAQAATDnAfktIgfp8AQAAfg1Jgfo5AgAAD45dBAAAi4Qk"
    text .= "QAEAAC1oAQAASJhJOcF+IouEJEgBAACD6E9ImEg50H0RTDlUJEgPjy4EAABmDx9EAABJwfgCSY1JA0mNQgNNhclJD0nJRY1YAUjB+QJNhdJJD0nCTI1S"
    text .= "A0GJyUjB+AJIhdJMD0nSScH6AkSJ0kE5yw+MzAIAAEWNSAIx27kCAAAARDnQD42oAgAAQSnCQQ+vykGD+gVBD5/DQSHbi3QkHA+v1g+vxkaNFApEAcJB"
    text .= "AcFEAcBNY9JIY9JImE1jyUeLFJdHKxSPRSsUl0UDFIdrwVxFa9JkQTnCfglFhNsPhVIEAACNBEmNBIFBOcIPj2gCAACDRCQYAYHH9AEAAItEJAyD+AEP"
    text .= "jmgCAACD+AIPhC8DAACB/ygjAAAPjzsDAACJ+YtcJAj32U1jVQRIY8lNidBMD6/RTInQScH6P0n37kljRQBIwfoHTCnSRYnCQcHqH0yNDAJFAcJMic5B"
    text .= "0fpNY9JMKdZNAcpIgf7PBwAAD47mAgAATWNdEIHr9AEAAEiBwfQBAABIY9tJD6/bSInYSJlJ9/lIicVJ9+5JacPoAwAASMH9P0jB+gdIAdhJidBImUkp"
    text .= "6EljbQhJ9/lIicNJ9+5IiwQkSMH7P0jB+gdIKdpJY10MTI0MAkgPr8tIadvoAwAASInISffuSInISCnZSMH4P0jB+gdIKdBIAehJD6/DSJlJ9/pJicJJ"
    text .= "9+5IichJwfo/SMH6B0wp0k6NFCJJ9+5Iwfk/SMH6B0gp0UgB6UkPr8tIichImUj3/kiJwUn37kiLBCRIwfk/SMH6B0gpykwB4kkBwA+I/gEAAEw5TCQQ"
    text .= "D47zAQAASDlUJCAPjugBAABMOVQkKA+P3QEAAE2FyQ+fwEmB+AUBAAAPj4oAAACEwA+EggAAAEiF0n4NSYH6AgIAAA+OsAEAAEg5VCRAfQtMOVQkSA+P"
    text .= "ngEAAEw5TCQwfR9MOUQkUH4YSDlUJFh9EUw5VCRID49+AQAAZg8fRAAATDlMJDgPjO38//+LhCRAAQAALWgBAABImEw5yA+NLv3//0hjhCRAAQAATDnA"
    text .= "D4/7/P//6Rj9//9Jgfg1AQAAf5mEwHSV6X7///9mDx9EAACNUAFFMdvpX/3//w8fRAAARCnBg/kFD5/D6TH9//9mLg8fhAAAAAAAiXwkYMdEJBgAAAAA"
    text .= "6Yz9//8PH4AAAAAAgf9oQgAAD4/cAAAAi1QkDIn7i0wkCPfbhdIPRN/pk/3//2YPH0QAAIN8JAwBD4/g+///gXwkCIgTAAAPjtL7//9BidmF2w+E7AAA"
    text .= "AInYjRRbiVkEwegfAdjR+IXSSJiLhISAAAAAiQGNQgMPScKNU//B+AI52A9M0IXbjUMDD0nDSGPSwfgCi5SUgAAAAEiYK5SEgAAAAEGJ0YNEJAwBi0Qk"
    text .= "DEiDwQxEiUn8g/gED4UW+///SIHE6AAAADHAW15fXUFcQV1BXkFfw2YPH0QAAIH/wF0AAH8Qi1wkCIn56dL8//8PH0QAAItcJGRIi0wkaEQPtlQkc0SL"
    text .= "XCR0i0QkYIXAeAxEOVwkGHwFg/sXflCBRCQI6AMAAItEJAg9WBsAAA+Fyfr//0GJ2YXbD4Ua////Zg8fRAAAxwEAAAAAx0EEAAAAAOlQ////Zg8fRAAA"
    text .= "gUQkCOgDAADpk/r//w8fAESNSwGF2358SGPDi3QkYEiNhISAAAAA6xEPH4AAAAAAiRBIg+gEhdt0IotQ/Exjw0GNWP858n/oi0QkYESJy0KJhISAAAAA"
    text .= "6WT///+LRCRgRTHARInLQomEhIAAAADpTf///8dEJBgJAAAAi1wkZEiLTCRoRA+2VCRzRItcJHTpGP///0xjw+uv"
    EdgeCode := LoadCode(text)
}
; Where the camera is, in tiles, zoomed all the way out: it circles CamFar tiles around your head.
; Measured from the flower grid in real pictures, and kept exact by the known width of the field.
global CamFar := 14.6
SetGeometry() {
    a := Tilt * 0.0174533, c1 := Cos(a), s1 := Sin(a), up := 0.9 + CamFar * s1, back := CamFar * c1
    Lens.c := c1, Lens.s := s1, Lens.up := up, Lens.back := back, Lens.f := windowHeight * 0.71407
    for v in [back * c1 + up * s1, c1, up * c1 - back * s1, s1, Lens.f, up]
        NumPut("int", Round(v * 1000), Geo, (A_Index - 1) * 4)
}
; Screen position to tiles from you and back. high = tiles above the ground.
ToField(x, y, high := 0) {
    yn := (y - windowHeight / 2) / Lens.f, z := (Lens.up - high) / Max(0.12, Lens.s + yn * Lens.c)
    return {side: (x - windowWidth / 2) / Lens.f * z, ahead: (z - (Lens.up - high) * Lens.s) / Lens.c - Lens.back}
}
ToScreen(side, ahead) {
    d := Lens.back + ahead, z := Max(1, d * Lens.c + Lens.up * Lens.s)
    return [Round(windowWidth / 2 + Lens.f * side / z), Round(windowHeight / 2 + Lens.f * (Lens.up * Lens.c - d * Lens.s) / z)]
}
; Takes one look at the field. Returns tokens as {side, ahead} in tiles from you, remembers how much
; grass is in each direction, and corrects your position from the edges of the field.
LookAround() {
    global Grass
    static room := 0, found := Buffer(80 * 20), work := 0, sides := Buffer(48, 0), lim := Buffer(20, 0)
    if !ScanCode
        LoadTokenCode()
    UpdateWindow(), SetGeometry(), Track(0)
    cells := (windowWidth // 4 + 1) * (windowHeight // 4 + 1)
    if (cells != room)
        work := Buffer(cells * 36), room := cells
    seenX := PosX, seenY := PosY, list := []
    bmp := Grab(windowX "|" windowY "|" windowWidth "|" windowHeight)
    Gdip_LockBits(bmp, 0, 0, windowWidth, windowHeight, &stride, &scan0, &data)
    DllCall(EdgeCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight, "ptr", work, "ptr", sides, "ptr", Geo)
    Grass := Map()
    row := windowWidth // 4 + 1
    for keys, v in Map("w", [0, 1], "wd", [0.7, 0.7], "d", [1, 0], "sd", [0.7, -0.7], "s", [0, -1], "sa", [-0.7, -0.7], "a", [-1, 0], "wa", [-0.7, 0.7])
        ; straight ahead is hidden behind you, so look past you on both sides
        Grass[keys] := keys = "w" ? Max(GrassAt(work, row, -1.6, 3.4), GrassAt(work, row, 1.6, 3.4)) : GrassAt(work, row, v[1] * 2.6, v[2] * 2.6)
    see := []
    loop 4
        o := (A_Index - 1) * 12, see.Push({far: NumGet(sides, o, "int") / 1000, lines: NumGet(sides, o + 4, "int"), off: NumGet(sides, o + 8, "int") / 1000})
    global LastSee := see
    if !Here
        FindGrass(work, row)
    else {
        Relocate(see, seenX, seenY)
        LookForMobs(scan0, stride)
        ; only look for tokens inside the field
        for v in [-Here.wide - PosX + 0.6, Here.wide - PosX - 0.6, -Here.long - PosY + 0.6, Here.long - PosY - 0.6, Lens.back]
            NumPut("int", Round(v * 1000), lim, (A_Index - 1) * 4)
        n := DllCall(ScanCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight
            , "ptr", work, "ptr", found, "ptr", Geo, "ptr", lim, "int")
        loop n {
            o := (A_Index - 1) * 20, x := NumGet(found, o, "int") * 4, y := NumGet(found, o + 4, "int") * 4
            if (!SawThrough && S["HudCorner"] = "Bottom left" && x < 330 && y > windowHeight - 160)     ; that's our own card
                continue
            spot := ToField(x, y, 0.7)
            spot.x := PosX + spot.side, spot.y := PosY + spot.ahead, spot.px := x, spot.py := y
            spot.kind := KINDS[NumGet(found, o + 12, "int")]
            list.Push(spot)
        }
        Remember(list)
    }
    Gdip_UnlockBits(bmp, &data)
    if (S["Debug"] && Here)
        SaveSamples(bmp, list)
    Gdip_DisposeImage(bmp)
    return list
}
GrassAt(work, row, side, ahead, off := 1, half := 7) {     ; share of grass around a spot, 0 to 1. "off" if it's off screen
    p := ToScreen(side, ahead), x := p[1] // 4, y := p[2] // 4
    if (x - half < 0 || y - half < 0 || x + half >= row - 1 || y + half > windowHeight // 4)
        return off
    sum := 0
    for c in [[half, half, 1], [half, -half, -1], [-half, half, -1], [-half, -half, 1]]
        sum += c[3] * NumGet(work, ((y + c[2]) * row + x + c[1]) * 4, "int")
    share := sum / (4 * half * half)
    return share > 0.93 ? 0 : share         ; a field always has flowers in it. Solid green is a gate or a wall
}
; Not in the field yet: the closest real patch of grass, as {side, ahead}, or 0.
FindGrass(work, row) {
    global Patch := 0
    best := 99
    loop 27 {
        side := A_Index - 14
        loop 21 {
            ahead := A_Index - 7, d := Sqrt(side ** 2 + ahead ** 2)
            if (d >= best || GrassAt(work, row, side, ahead, 0, 4) < 0.25)
                continue
            solid := 0                  ; big enough to be a field
            for v in [[1.5, 0], [-1.5, 0], [0, 1.5], [0, -1.5], [3, 0], [-3, 0], [0, 3], [0, -3]]
                solid += GrassAt(work, row, side + v[1], ahead + v[2], 0, 4) > 0.2
            if (solid >= 4)
                best := d, Patch := {side: side, ahead: ahead, dist: d}
        }
    }
}
; ---------------------------------------------------------------- the token brain
; What each kind is worth. Tabby Love is permanent, so it always wins. Kinds are told apart by color.
global KINDS := ["Honey", "Focus", "Tabby", "Bomb", "Haste"]
global WORTH := Map("Honey", 1.2, "Focus", 2.2, "Tabby", 6, "Bomb", 2, "Haste", 2)
global Tracks := [], Lives := Map(), Target := 0
; How long a kind stays on the ground, in seconds. Starts as a guess and learns from watching.
LifeOf(kind) {
    if !Lives.Has(kind)
        Lives[kind] := Number(IniRead(INI, "Tokens", kind " life", 10))
    return Lives[kind]
}
; Keeps a list of everything seen, with a timer on each. Tokens stay put; damage numbers float off
; and bees fly around, so only things seen twice in the same spot count.
Remember(list) {
    global Tracks, Target
    now := A_TickCount
    for t1 in Tracks
        t1.here := false
    for spot in list {
        best := 0, near := 1.1
        for t1 in Tracks {
            d := Sqrt((t1.x - spot.x) ** 2 + (t1.y - spot.y) ** 2)
            if (d < near && !t1.here)
                best := t1, near := d
        }
        if best {
            best.x += (spot.x - best.x) * 0.5, best.y += (spot.y - best.y) * 0.5
            best.last := now, best.hits++, best.missed := 0, best.here := true
            if (spot.kind != best.kind && ++best.other >= 3)
                best.kind := spot.kind, best.other := 0
        } else
            Tracks.Push({x: spot.x, y: spot.y, kind: spot.kind, first: now, last: now, hits: 1, missed: 0, other: 0, tries: 0, at: 0, here: true})
    }
    i := Tracks.Length
    while (i > 0) {
        t1 := Tracks[i], d := Sqrt((t1.x - PosX) ** 2 + (t1.y - PosY) ** 2)
        if (!t1.here && d > 1.6)        ; right next to you it can be hidden behind you
            t1.missed++
        if (t1.at && !t1.here && now - t1.last > 150) {     ; we were on it and it's gone: got it
            Stat.tokens++, Tracks.RemoveAt(i)
            if (Target = t1)
                Target := 0
        } else if (t1.missed >= (t1.hits < 3 ? 2 : 4) || now - t1.last > 2500) {
            age := (t1.last - t1.first) / 1000
            if (t1.hits >= 5 && !t1.tries && age < 40) {    ; watched it despawn, so learn from it
                life := LifeOf(t1.kind)
                Lives[t1.kind] := Max(4, Min(40, life + (age - life) * (age > life ? 0.4 : 0.05)))
                IniWrite Round(Lives[t1.kind], 1), INI, "Tokens", t1.kind " life"
            }
            Tracks.RemoveAt(i)
            if (Target = t1)
                Target := 0
        }
        i--
    }
}
; Is it worth going for? Value for the time it costs, a bonus for others close to it, and never one
; that will be gone before we get there.
BestToken(place) {
    global Target
    now := A_TickCount, best := 0, bestScore := 0, speed := Max(6, LastSpeed * SpeedFix / 4), part := Room(place)
    for t1 in Tracks {
        age := (now - t1.first) / 1000, life := LifeOf(t1.kind)
        if (t1.hits < 2 || now - t1.first < 120 || t1.tries >= 2)
            continue
        if (age > life * 2.5 + 5)       ; no token lies around this long, so it's something else
            continue
        if (Abs(t1.x) > place.wide * part || Abs(t1.y) > place.long * part)
            continue
        if (Foes.Length && Risky(t1.x, t1.y))
            continue
        dist := Sqrt((t1.x - PosX) ** 2 + (t1.y - PosY) ** 2), time := dist / speed + 0.1
        if (age < life && age + time > life + 0.5)
            continue
        gain := WORTH[t1.kind]
        if (t1.kind = "Haste" && LastSpeed > S["Speed"] * 1.85)
            gain := 0.8                ; Haste is nearly maxed out already
        for t2 in Tracks
            if (t2 != t1 && t2.hits >= 2 && !t2.tries && Abs(t2.x - t1.x) + Abs(t2.y - t1.y) < 4)
                gain += WORTH[t2.kind] * 0.3
        score := gain / (time + 0.35) * (t1 = Target ? 1.5 : 1)    ; don't keep changing its mind
        if (score > bestScore)
            best := t1, bestScore := score
    }
    return Target := best
}
; Saves small pictures of what it takes for tokens, so rare ones can be learned from real ones.
SaveSamples(bmp, list) {
    static last := 0, count := 0
    if (A_TickCount - last < 1500 || count >= 200 || !list.Length)
        return
    last := A_TickCount
    DirCreate "logs\tokens"
    for t in list {
        if (A_Index > 6 || t.px < 40 || t.py < 40 || t.px > windowWidth - 40 || t.py > windowHeight - 40)
            continue
        cut := Gdip_CloneBitmapArea(bmp, t.px - 40, t.py - 40, 80, 80)
        Gdip_SaveBitmapToFile(cut, "logs\tokens\" t.kind "-" Format("{:03}", ++count) ".jpg", 90), Gdip_DisposeImage(cut)
    }
}
; The edges of the field tell where you really are, however fast you run and whatever pushed you.
Relocate(see, seenX, seenY) {
    global PosX, PosY, SpeedFix, FixCount, BearNew
    static far := [0, 0], anchor := [0, 0, 0, 0], heading := [0, 0]
    ok := []
    for e in see
        ok.Push(e.lines >= (A_Index = 4 ? 3 : 5) && e.off <= 1.5)
    spots := [Middle(ok[1], see[1].far, ok[2], see[2].far, "wide", seenX)
        , Middle(ok[3], see[3].far, ok[4], see[4].far, "long", seenY)]
    if (FixCount < 0)
        FixCount := 0, far := [0, 0], anchor := [OdoX, OdoY, seenX, seenY]
    loop 2 {
        real := spots[A_Index], half := A_Index = 1 ? Here.wide : Here.long
        if (real = "" || Abs(real) > half + 2)
            continue
        off := real - (A_Index = 1 ? seenX : seenY)
        if (Abs(off) > 2.5) {           ; a big jump has to show up twice in a row
            if (far[A_Index] = 0 || Abs(off - far[A_Index]) > 2) {
                far[A_Index] := off
                continue
            }
        }
        FixCount++
        share := Abs(off) > 2.5 ? 1 : 0.8
        far[A_Index] := 0
        ; learn your speed on straight runs: how far did we really get compared to what we thought?
        odo := A_Index = 1 ? OdoX : OdoY
        way := A_Index = 1 ? InStr(Dirs, "d") - InStr(Dirs, "a") : InStr(Dirs, "w") - InStr(Dirs, "s")
        way := way > 0 ? 1 : way < 0 ? -1 : 0
        went := odo - anchor[A_Index], got := real - anchor[A_Index + 2]
        if (way != heading[A_Index] || !way || Abs(off) > 2.5)
            heading[A_Index] := way, anchor[A_Index] := odo, anchor[A_Index + 2] := real
        else if (Abs(went) > 2) {
            if (got / went > 0.5 && got / went < 2.2)
                SpeedFix := Max(0.7, Min(2.2, SpeedFix * (1 + (BearNew > 0 ? 0.8 : 0.35) * (got / went - 1)))), BearNew := Max(0, BearNew - 1), OnBear && KeepFix()
            anchor[A_Index] := odo, anchor[A_Index + 2] := real
        }
        if (A_Index = 1)
            PosX += off * share
        else
            PosY += off * share
    }
}
Middle(okPlus, plus, okMinus, minus, side, guess) {
    half := Here.%side%
    if (okPlus && okMinus && Abs(plus + minus - 2 * half) < 5) {
        global CamFar                   ; both edges in sight: the field's known size gives the exact zoom
        off := 2 * half / (plus + minus)
        if (off > 0.8 && off < 1.25)
            CamFar := Max(10, Min(20, CamFar * (1 + 0.2 * (off - 1))))
        return (minus - plus) / 2
    }
    a1 := okPlus ? half - plus : "", b1 := okMinus ? minus - half : ""
    if (a1 = "" || b1 = "")
        return a1 = "" ? b1 : a1
    return Abs(a1 - guess) < Abs(b1 - guess) ? a1 : b1
}
EdgeAhead(keys) => Grass.Has(keys) && Grass[keys] < 0.10

/*
#define SUM(x0,y0,x1,y1) (cum[(y1)*S+(x1)]-cum[(y0)*S+(x1)]-cum[(y1)*S+(x0)]+cum[(y0)*S+(x0)])
(* Distance from you to where the grass ends: right, left, front, back, in 1/1000 tiles, each with its
   number of agreeing lines and their spread. out: 4 x (distance, lines, spread). *)
__attribute__((ms_abi,section(".text.b"))) int edges(const unsigned *px,int pitch,int W,int H,int *cum,int *out,const int *g){
  int w=W/4,h=H/4,S=w+1; long long k=H;
  for(int x=0;x<=w;x++)cum[x]=0;
  for(int y=0;y<h;y++){int row=0;cum[(y+1)*S]=0;
    for(int x=0;x<w;x++){unsigned c=px[(y*4+2)*pitch+x*4+2];int R=c>>16&255,G=c>>8&255,B=c&255,m=R>B?R:B;
      row+=(G>m+18&&(G>112||(G-m)*100>G*42));cum[(y+1)*S+x+1]=cum[y*S+x+1]+row;}}
  for(int d=0;d<4;d++){
    int list[24],n=0;
    for(int o=-6000;o<=6000;o+=1000){
      if(d>1&&o>-2000&&o<2000)continue;
      if(d<2&&o>5000)continue;
      int good=-1,tail=0;
      for(int t=0;t<=(d<2?17000:d==2?24000:9000);t+=500){
        int s=d==0?t:d==1?-t:o,a=d==2?t:d==3?-t:o;
        long long z=g[0]+(long long)a*g[1]/1000,z1=z-g[1]/2,z2=z+g[1]/2; if(z1<2000)break;
        long long X0=W/2+(s-500LL)*g[4]/z/1000,X1=W/2+(s+500LL)*g[4]/z/1000;
        long long Y0=H/2+(g[2]-(a+500LL)*g[3]/1000)*g[4]/z2/1000,Y1=H/2+(g[2]-(a-500LL)*g[3]/1000)*g[4]/z1/1000;
        if(X0<0||X1>=W-4||Y1>=H-4||Y0<60*k/1009)break;
        #define HIT(l,u,r,b) (X1>(l)&&X0<(r)&&Y1>(u)&&Y0<(b))
        if(HIT(0,0,262,515)||HIT(0,H-149,310,H)||HIT(W/2-270,H-109,W/2+390,H)||HIT(W-190,380,W,570)||HIT(W-360,H-79,W,H))break;
        int x0=X0/4,x1=X1/4,y0=Y0/4,y1=Y1/4;if(x1<x0+2)x1=x0+2;if(y1<y0+1)y1=y0+1;
        int v=SUM(x0,y0,x1,y1);
        if(v*100>92*(x1-x0)*(y1-y0)&&x1-x0>5&&y1-y0>5){tail=9;break;} (* solid green without flowers: the green gate *)
        if(v*100>13*(x1-x0)*(y1-y0)){good=t;tail=0;}else tail++;
      }
      if(good>=0&&tail>=(d==3?2:3)&&n<24){int i=n++;while(i>0&&list[i-1]>good){list[i]=list[i-1];i--;}list[i]=good;}
    }
    out[d*3]=n?list[n/2]:0;out[d*3+1]=n;out[d*3+2]=n?list[(n*3)/4<n?(n*3)/4:n-1]-list[n/4]:0;
  }
  return 0;}
#define SUM(c,x0,y0,x1,y1) ((c)[(y1)*S+(x1)]-(c)[(y0)*S+(x1)]-(c)[(y1)*S+(x0)]+(c)[(y0)*S+(x0)])
(* classes per cell: 0 grass 1 dark 2 neutral-mid gray 3 white 4 gold 5 lime 6 orange-brown 7 other *)
(* 0 grass 1 dark 2 light gray 3 white 4 gold 5 lime 6 brown/orange 7 other 8 mid gray *)
static inline __attribute__((always_inline)) int cls(unsigned c){int R=c>>16&255,G=c>>8&255,B=c&255,mx=R>G?R:G,mn=R<G?R:G;if(B>mx)mx=B;if(B<mn)mn=B;
 if(G>195&&G>R+45&&G>B+45)return 5;
 if(G>R+18&&G>B+18)return 0;
 if(R>78&&G*100>R*70&&G<=R&&B*100<R*50&&R>=G)return 4;
 if(mx<88)return 1;
 if(R>84&&R>B+26&&G>=B-4&&G*100<=R*88&&G*100>R*45)return 6;
 if(mx-mn<24)return mn>205?3:mn>138?2:8;
 return 7;}
(* Tokens: discs that cover the grass between flowers. out: x,y,radius (in 4 px cells),kind,score. c: work buffer. *)
__attribute__((ms_abi,section(".text.c"))) int det(const unsigned*px,int pitch,int W,int H,int*c,int*out,const int*g,const int*lim){
 const int K=36,greenmax=14;
 int w=W/4,h=H/4,S=w+1,n=0;
 for(int i=0;i<9*(h+1)*S;i++)c[i]=0;
 for(int k=0;k<9;k++){int*q=c+k*(h+1)*S;for(int y=0;y<h;y++){int row=0;for(int x=0;x<w;x++){row+=cls(px[(y*4+2)*pitch+x*4+2])==k;q[(y+1)*S+x+1]=q[y*S+x+1]+row;}}}
 int P=(h+1)*S;
 for(int pass=0;pass<2;pass++)
 for(int y=100*H/4036;y<900*H/4036;y++){
  long long den=g[3]+(y*4-H/2)*1000LL*g[1]/g[4];if(den<200)continue;long long z=g[5]*1000LL/den;if(z>32000||z<3000)continue;
  int t=g[4]*25LL/z; (* cells per tile, x100 *) int rx=(t*(pass?K*45:K*100)/100+5000)/10000,ry=(t*K*(pass?95:62)/100+5000)/10000;if(rx<2)continue; long long ah=(z-(long long)g[5]*g[3]/1000)*1000/g[1]-lim[4]; if(ah<lim[2]||ah>lim[3])continue;if(ry<2)ry=2;
  for(int x=W*137/4000;x<W*906/4000;x++){ if(x-rx<0||x+rx+1>w||y-ry<0||y+ry+1>h)continue; {long long sd=(x*4-W/2)*z*1000/g[4];if(sd<lim[0]||sd>lim[1])continue;if(sd>-900&&sd<900&&ah>-900&&ah<1900)continue;}
   int a=(2*rx+1)*(2*ry+1),v[9];for(int k=0;k<9;k++)v[k]=SUM(c+k*P,x-rx,y-ry,x+rx+1,y+ry+1);
   if(v[0]*100>greenmax*a)continue;
   int gold=v[4]*100/a,lime=v[5]*100/a,dark=v[1]*100/a,lg=v[2]*100/a,white=v[3]*100/a,org=v[6]*100/a,mg=v[8]*100/a,kind=0,sc=0,neu=lg+white+mg;
   if(pass){if(gold>=68)kind=1,sc=gold-25;else if(lime>=45&&lime+dark>=70)kind=2,sc=lime+dark-25;else if(dark>=38&&org+gold>=16&&dark+org+gold>=80)kind=3,sc=dark+org+gold-25;}
   else if(gold>=52)kind=1,sc=gold+org/2; else if(lime>=22&&lime+neu+dark>=62&&white<80)kind=2,sc=lime+neu+dark;
   else if(dark>=30&&org+gold>=14&&dark+org+gold+mg>=72)kind=3,sc=dark+org+gold; else if(dark>=60)kind=4,sc=dark;
   else if(neu+dark>=84&&neu>=55&&(lg>=24||dark>=9)&&mg+dark>=9&&white<82)kind=5,sc=neu+dark-(lg<24?12:0);
   if(!kind)continue; sc=sc*4-v[0]*100/a*3;
   int i,hit=-1;for(i=0;i<n;i++){int dx=out[i*5]-x,dy=out[i*5+1]-y;if(dx<0)dx=-dx;if(dy<0)dy=-dy;int R0=(t*K+5000)/10000;if(dx*10<26*R0&&dy*10<22*R0){hit=i;break;}}
   if(hit>=0){if(sc>out[hit*5+4]){out[hit*5]=x;out[hit*5+1]=y;out[hit*5+2]=rx;out[hit*5+3]=kind;out[hit*5+4]=sc;}}
   else if(n<80){int*o=out+5*n++;o[0]=x;o[1]=y;o[2]=rx;o[3]=kind;o[4]=sc;}
  }}
 return n;}
*/
