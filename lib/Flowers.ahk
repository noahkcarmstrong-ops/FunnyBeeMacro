; The flower map: our own map of the field. Every zone's exact size is in Map.ahk. Which flower stands where is random on every server,
; but on one server it stays the same, so the macro learns that while it farms. After that one picture is enough to know the exact tile
; and the direction, also when giant mushrooms hide the edges, when half of the field is eaten, after a push, or when the camera gets spun.
; It also knows what's eaten and what's full. That's what the pattern "Most optimal" walks by.
global Flower := {at: -99999, miss: 0, turn: 0, tries: 0, x: 0, y: 0}, Gardens := Map(), GridSide := 0, GridAhead := 0, GridUp := 0, GridBack := 0
global FM := 71, FR := 17, FPAD := 16          ; the map is 71 x 71 tiles, and we look 17 tiles around us. The field starts at tile 16

Garden() {
    key := Stat.field "|" GameId()
    if !Gardens.Has(key)
        Gardens[key] := {data: Buffer(FM * FM * 9 + 2, 0), kinds: [0, 0, 0], tiles: 0, exact: [false, false], room: [[-9, 9], [-9, 9]], dir: false, dark: [], fitAt: 0, want: [0, 0], same: [0, 0], full: [0, 0], field: Stat.field}
    return Gardens[key]
}
ForgetGarden() {
    key := Stat.field "|" GameId()
    if Gardens.Has(key)
        Gardens.Delete(key)
    Flower.at := -99999, Flower.miss := 0, Flower.turn := 0
}
OnMap() => A_TickCount - Flower.at < 1500       ; the flowers say where we are
; We know this zone's flowers well enough to tell all four ways apart. Then only they decide which way the camera looks. The older checks
; go by the look of things, and bamboo popping into view made them turn a camera that was fine.
FlowersRule() {
    if !Here
        return false
    g := Garden(), all := g.kinds[1] + g.kinds[2] + g.kinds[3]
    return g.tiles >= 220 && all && Max(g.kinds*) < all * 0.9
}
; The map is complete and we were on it a moment ago. Then we know our spot by our own steps, also when nothing is in sight
MapSure() {
    if (!Here || A_TickCount - Flower.at > 20000)
        return false
    g := Garden()
    return g.exact[1] && g.exact[2] || EnvSure()
}
MapEdge(keys) {
    x := PosX + (InStr(keys, "d") ? 1.5 : InStr(keys, "a") ? -1.5 : 0), y := PosY + (InStr(keys, "w") ? 1.5 : InStr(keys, "s") ? -1.5 : 0)
    return Abs(x) > Here.wide && Abs(x) > Abs(PosX) || Abs(y) > Here.long && Abs(y) > Abs(PosY)
        || Here.HasProp("round") && (x / Here.wide) ** 2 + (y / Here.long) ** 2 > 1.12 && (x / Here.wide) ** 2 + (y / Here.long) ** 2 > (PosX / Here.wide) ** 2 + (PosY / Here.long) ** 2
}
; Places where something big blocks the view. It remembers them and stays away
NearDark(x, y) {
    for spot in Garden().dark
        if (Abs(x - spot[1]) < 2.2 && Abs(y - spot[2]) < 2.2)
            return true
    return false
}
; Nothing to see here: remember that, and step back to where we last saw the flowers
LeaveDark(place) {
    if (!MapSure() || OnMap() || Hopping)
        return false
    dark := Garden().dark
    if !NearDark(PosX, PosY)
        dark.Push([PosX, PosY]), Log("Something blocks the view at " Round(PosX, 1) ", " Round(PosY, 1) " in " Stat.field ". I'll stay away from there")
    if (dark.Length > 25)
        dark.RemoveAt(1)
    Status("Can't see here, stepping back"), at := Flower.at
    GoToSpot(Flower.x, Flower.y, place), Steer(""), Wait(80), LookAround()
    if (Flower.at = at)
        GoToSpot(0, 0, place), Steer(""), Wait(80), LookAround()
    return true
}
FieldTool(op, g, lab := 0, full := 0, a := 0, b := 0, c := 0, e := 0, t := 0, out := 0) => DllCall(FieldCode, "int", op, "ptr", g.data, "ptr", lab, "ptr", full, "int", FR, "int", a, "int", b, "int", c, "int", e, "ptr", t, "ptr", out, "int")

; With every picture: read the flowers, find them on the map, and add what's new.
FlowerLook(scan0, stride, &x, &y) {
    static lab := Buffer((2 * FR + 1) ** 2), full := Buffer((2 * FR + 1) ** 2), k := Buffer(96)
    if !FlowerCode
        LoadFlowerCode()
    for i, v in [windowWidth / 2, windowHeight / 2, Lens.f, Lens.c, Lens.s, GridUp, GridBack, GridSide, GridAhead, 1 / 14, 1, 100 * UiSize]
        NumPut("double", v, k, (i - 1) * 8)
    n := DllCall(FlowerCode, "ptr", scan0, "int", stride // 4, "int", windowWidth, "int", windowHeight, "ptr", k, "int", FR, "ptr", lab, "ptr", full, "int")
    if (n < 30)
        return
    g := Garden(), a := Round(x + GridSide + Here.wide - 0.5) + FPAD, b := Round(y + GridAhead + Here.long - 0.5) + FPAD
    if (g.tiles < 90) {                 ; still empty
        g.tiles := Max(g.tiles, FieldTool(0, g, lab, full, a, b, A_TickCount // 1000)), CountFlowers(g)
        return
    }
    long0 := A_TickCount - Flower.at > 3000
    if !(hit := FindOnMap(g, lab, a, b, 2, 0))
        if (Flower.miss >= 2)
            hit := FindOnMap(g, lab, a, b, long0 ? 18 : 10, 0)
    if !hit {
        Flower.miss++
        if (Flower.miss >= 4 && Mod(Flower.miss, 4) = 0 && n >= 110 && g.tiles >= 220)
            loop 3
                if (hit := FindOnMap(g, lab, a, b, 14, A_Index)) {
                    Flower.turn := A_Index, Flower.spot := FieldSpot(a + hit.x, b + hit.y, A_Index)
                    global CamTime := 0
                    return
                }
        if (Flower.miss > 60 && n > 130)   ; another server, or a map that started out wrong
            Log("These aren't the flowers I know. Starting a new map of " Stat.field), ForgetGarden()
        return
    }
    if (Abs(hit.x) + Abs(hit.y) > 3)
        Log("The flowers say " hit.x ", " hit.y " tiles over (" hit.points " points, " hit.tiles " flowers)")
    if hit.x
        ShiftMe(1, hit.x), x += hit.x
    if hit.y
        ShiftMe(2, hit.y), y += hit.y
    FieldTool(0, g, lab, full, a + hit.x, b + hit.y, A_TickCount // 1000)
    Flower.at := A_TickCount, Flower.miss := 0, Flower.turn := 0, Flower.x := PosX, Flower.y := PosY
    if g.dir
        global DirAt := A_TickCount
    if (A_TickCount - g.fitAt > 500)
        g.fitAt := A_TickCount, CountFlowers(g), FitGarden(g, &x, &y)
}
FindOnMap(g, lab, a, b, range, turn) {
    static t := Buffer(16), out := Buffer(40)
    all := g.kinds[1] + g.kinds[2] + g.kinds[3]
    for i, c in g.kinds
        NumPut("int", Round(100 * Ln(0.8 / Max(0.03, c / Max(1, all)))), t, (i - 1) * 4)
    NumPut("int", -161, t, 12)
    FieldTool(1, g, lab, 0, a, b, range, turn, t, out)
    points := NumGet(out, 0, "int"), next := Max(-500, NumGet(out, 16, "int"))
    ; in a field that's nearly all white (Pineapple) every flower says less, but many of them together are just as sure
    if (points < (turn ? 1600 : NumGet(out, 4, "int") >= 150 ? 600 : 1100) || points - next < (turn ? 1000 : 750))
        return 0
    return {points: points, tiles: NumGet(out, 4, "int"), x: NumGet(out, 8, "int"), y: NumGet(out, 12, "int")}
}
; where the bear stands, when its tile on the map is a, b and the camera is turned
FieldSpot(a, b, turn) {
    x := a - FPAD + 0.5 - Here.wide, y := b - FPAD + 0.5 - Here.long
    return turn = 1 ? [x - GridAhead, y + GridSide] : turn = 2 ? [x + GridSide, y + GridAhead] : turn = 3 ? [x + GridAhead, y - GridSide] : [x - GridSide, y - GridAhead]
}
CountFlowers(g) {
    static out := Buffer(600)
    FieldTool(2, g, , , , , , , , out)
    g.kinds := [NumGet(out, 568, "int"), NumGet(out, 572, "int"), NumGet(out, 576, "int")], g.tiles := g.kinds[1] + g.kinds[2] + g.kinds[3], g.lines := [[], []]
    loop 2 {
        i := A_Index
        loop FM
            g.lines[i].Push(NumGet(out, ((i - 1) * FM + A_Index - 1) * 4, "int"))
    }
}
; The flowers we've seen can't stick out of the field. So the more of it we've seen, the less it can be shifted, until only one way is left.
; Things in the way only hide flowers, they never add any. That makes this a lot surer than looking for edges.
; Snow behind a fence or a cactus looks like a few white flowers. A real row is full, so only rows at least half as full as the best count.
FitGarden(g, &x, &y) {
    loop 2 {
        i := A_Index
        if g.exact[i]                   ; seen from end to end. Nothing moves it anymore
            continue
        line := g.lines[i], size := Round(2 * (i = 1 ? Here.wide : Here.long)), top := 1
        for k, v in line
            if (v > line[top])
                top := k
        if (line[top] < 8)
            continue
        least1 := Max(5, line[top] * (Here.HasProp("round") ? 0.3 : 0.5)), lo := hi := top
        while (lo > 1 && (line[lo - 1] >= least1 || lo > 2 && line[lo - 2] >= least1))
            lo--
        while (hi < FM && (line[hi + 1] >= least1 || hi < FM - 1 && line[hi + 2] >= least1))
            hi++
        while (line[lo] < least1)
            lo++
        while (line[hi] < least1)
            hi--
        if (hi - lo + 1 > size) {       ; more than fits in the field, so something else is in there. Then it proves nothing
            g.room[i] := [0, 0], g.want[i] := 0
            continue
        }
        least := FPAD + 1 - lo, most := FPAD + size - hi    ; how far it may still be shifted
        move := least > 0 ? least : most < 0 ? most : 0
        if (Abs(move) > 1 && EnvSure())          ; the map of the island just said where we are, and that beats counting rows
            continue
        if move {                       ; only when it says the same three times
            g.same[i] := g.want[i] = move ? g.same[i] + 1 : 1, g.want[i] := move
            if (g.same[i] < 3)
                continue
            Log("The flower map fits " Abs(move) " tiles " (i = 1 ? move > 0 ? "right" : "left" : move > 0 ? "ahead" : "back") " of where I thought")
            ShiftGarden(g, i, move), ShiftMe(i, move), i = 1 ? x += move : y += move
            least -= move, most -= move
        }
        g.want[i] := 0, g.room[i] := [least, most]
        g.full[i] := least = most ? g.full[i] + 1 : 0
        if (g.full[i] >= 4)
            g.exact[i] := true, Log("Saw the whole " (i = 1 ? "width" : "length") " of " Stat.field ", so the map is exact now")
    }
}
ShiftGarden(g, axis, by) {
    FieldTool(3, g, , , axis = 1 ? by : 0, axis = 2 ? by : 0)
    if g.HasProp("lines") {             ; the same in the counts we already made
        old := g.lines[axis], new := []
        loop FM
            new.Push(A_Index - by >= 1 && A_Index - by <= FM ? old[A_Index - by] : 0)
        g.lines[axis] := new
    }
}
; We stand somewhere else than we thought: everything we remember moves along.
ShiftMe(axis, by) {
    global PosX, PosY
    axis = 1 ? PosX += by : PosY += by
    Env.moved[axis] += by
    if Sight.pose
        axis = 1 ? Sight.pose.x += by : Sight.pose.y += by
    for group in [Tracks, Foes, Fakes]
        for item in group {
            axis = 1 ? item.x += by : item.y += by
            if item.HasProp("lastX")
                axis = 1 ? item.lastX += by : item.lastY += by
        }
}
; The map only fits when we turn it: then the camera got spun. Turn it back, and we know the exact spot too.
FlowerUnturn() {
    global Cam, CamTime, CamChecked, Tracks, Target, Bump, PosX, PosY, KnowSpot, DirAt, Quarter, BigOff, Spun
    way := Flower.turn, spot := Flower.spot, Flower.turn := 0, was := Cam
    if Env.turn
        ForgetGarden()                  ; the map says so, and then the flowers were learned the wrong way round
    else if (e := EnvNow()) {           ; the flowers can be learned wrong. What stands around the zone can't
        way := e.dir, spot := [e.x, e.y]
        if !way {
            Log("The flowers say the camera is turned, but the map says it isn't. Learning the flowers again")
            ForgetGarden(), EnvForget(), Tracks := [], Target := 0, Bump := 0
            if (e.spot >= 2.5)
                PosX := e.x, PosY := e.y, Env.at := A_TickCount
            CamTime := CamChecked := KnowSpot := A_TickCount
            return
        }
    }
    by := Env.turn ? "map" : "flowers", EnvForget()
    Status("Turning the camera back"), Steer("")
    Turn(way = 1 ? -2 : way = 2 ? 4 : 2), Wait(120)
    Cam := was, PosX := spot[1], PosY := spot[2], Tracks := [], Target := 0, Bump := 0, Quarter := false, BigOff := 0, Spun := 0
    KnowSpot := CamTime := CamChecked := A_TickCount, Flower.miss := 2
    Log("The camera was turned. The " by " told me how, fixed")
    HoldMouse()
}
; Standing still with a straight camera: which way is it turned? True when the flowers could tell
FlowerFace() {
    if (!Here || Garden().tiles < 220)
        return false
    Steer("")
    loop 3 {
        Flower.miss := 3, LookAround()
        if Flower.turn
            return (FlowerUnturn(), true)
        if (A_TickCount - Flower.at < 150)
            return true
        Wait(80)
    }
    return false
}
; ---- "Most optimal": the place with the most pollen left for the time it takes to get there
SmartSpot(place) {
    static t := Buffer(32), out := Buffer(12), skip := Buffer(FM * FM, 0)
    if !FieldCode
        return [0, 0]
    g := Garden(), DllCall("RtlZeroMemory", "ptr", skip, "uptr", FM * FM)
    wide := Max(0, place.wide - 2.5), long := Max(0, place.long - 2.5), best := [0, 0]
    for i, v in [Round(-wide + place.wide - 0.5) + FPAD, Round(wide + place.wide - 0.5) + FPAD, Round(-long + place.long - 0.5) + FPAD, Round(long + place.long - 0.5) + FPAD
        , Round(PosX + place.wide - 0.5) + FPAD, Round(PosY + place.long - 0.5) + FPAD, Max(20, Round(LastSpeed * SpeedFix * 2.5)), 3]
        NumPut("int", v, t, (i - 1) * 4)
    loop 6 {
        FieldTool(4, g, 0, skip, A_TickCount // 1000, , , , t, out)
        a := NumGet(out, 0, "int"), b := NumGet(out, 4, "int"), best := [a - FPAD + 0.5 - place.wide, b - FPAD + 0.5 - place.long]
        if (!(Foes.Length && Risky(best[1], best[2])) && !InSolid(best[1], best[2]) && !NearDark(best[1], best[2]) && Abs(best[1] - PosX) + Abs(best[2] - PosY) > 1)
            return best
        loop 5 {                        ; not there. Somewhere else then
            j := A_Index - 3
            loop 5
                i := A_Index - 3, a + i >= 0 && a + i < FM && b + j >= 0 && b + j < FM && NumPut("char", 1, skip, (b + j) * FM + a + i)
        }
    }
    return best
}
global FieldCode := 0, FlowerCode := 0
LoadFlowerCode() {
    global FieldCode, FlowerCode
    text := ""
    text .= "8w8e+kFXQVZBVUFUVVdWU0iB7AgBAABIiYwkUAEAAESJwUWJyEyLjCRwAQAAiZQkWAEAAIuEJHgBAACJz/JFDyxRWA8ptCSAAAAAjVwAAUQPKZQkwAAA"
    text .= "APJFDxBRUA8pvCSQAAAARA8phCSgAAAARA8pjCSwAAAAQWnSBgEAAEQPKZwk0AAAAEQPKaQk4AAAAEQPKawk8AAAAEhjwsH6H0hpwB+F61FIwfglKdBB"
    text .= "adLgAQAAQYnHSGPCwfofSGnAH4XrUUjB+CUp0IlEJBRDjQQSKcdBacJ8AQAAiXwkPEhj0MH4H0hp0h+F61FIwfolKcJBacJEAgAAQYnVSGPQwfgfSGnS"
    text .= "H4XrUUjB+iUpwkFpwmgBAACJVCQMSGPQwfgfSGnSH4XrUUjB+iUp0AHIiUQkKEFpwtIAAABIY9DB+B9IadIfhetRSMH6JSnQRAHAiUQkTEFrwnBIY9DB"
    text .= "+B9IadIfhetRSMH6JSnQRAHAiUQkWInIwegfAcjR+EGJw0Fpwg4BAABIY9DB+B9IadIfhetRSMH6JSnQQWnS5gAAAEQB2IlEJERIY8LB+h9IacAfhetR"
    text .= "SMH4JSnQRAHYiUQkSIuEJHgBAAD32DmEJHgBAAAPjNkEAABIY+uLnCR4AQAASJhFjWD4TGOcJHgBAADHRCR8AAAAAESNcfxBicGDwwFIiUQkaEiLvCRw"
    text .= "AQAAiVwkeEyJ2UWJ40yLpCSIAQAARIlsJBBIiWwkcESJfCQIRYn3Dx+AAAAAAGZFD+/tTItEJGhEiUwkXEmNHAxIi4QkgAEAAPJFDyrpSIlMJGBMiQQk"
    text .= "TYngTI0sCEyJ7g8fRAAASIsEJEUx5MdEJEAAAAAAuvr///9EiWQkMDHtSYn0xgQGAMYEAwDyRA8QZyjyRA8QT0DyRA8QXyDHRCRUAAAAAGZBDyj8x0Qk"
    text .= "UAAAAADyDxBfSPJBD1n78kUPWM2JRCQs8kQPEEcwx0QkOAAAAADyDxBvGMdEJDQAAAAA6w8PHwCDwgKD+ggPhNQBAABmD+/AZg8ozfIPKsLyD1nD8kEP"
    text .= "WMHyQQ9YwPIPWcjyD1jPZkQPL9F3y/JBD1nDZg8o5fIPEFcQ8kEPWeTyD1zg8g9Z4vIPXuHyD1hnCPIPLMxBOcp/nkE5y36ZZg/v5IlUJBjyDxA3uPr/"
    text .= "///yDypkJCxEiVQkHPIPWGc4SIl8JCAPHwBmD+/A8g8qwPIPWcPyD1jE8g9ZwvIPXsHyD1jG8g8s0IP6Aw+O9wAAAEE51w+O7gAAADlUJAh+CjlMJBQP"
    text .= "j94AAAA5TCQQQQ+cwjlMJAxBD5/BRYTKdAo5VCQ8D4y/AAAAOVQkKH0KOUwkTA+MrwAAADlUJERBD5zCOVQkSEEPn8FFhMp0CjlMJFgPjJAAAABEi4wk"
    text .= "WAEAAEiLvCRQAQAARA+vyUEB0U1jyUKLFI9BidEPtvYPttJBwekQQYnyifdFD7bJQTnxRQ9N0UE50kQPTNJBOfFBD075OdcPT/pEa+5kg8UBRWvxfUU5"
    text .= "9Q+OngEAAERr8nNFOfUPjpEBAABEidJFa9Itg0QkMAEp+mvSZEQ50g+fwg+20gFUJEAPHwCDwAKD+AgPhdT+//+LVCQYRItUJBxIi3wkIIPCAoP6CA+F"
    text .= "Nv7//2YuDx+EAAAAAABMieZEi2QkMIP9Kw+OkgAAAEFr1GRrxR45wg+MUAEAAItEJDSLTCQ4ugEAAAA5yH0Ji0QkOLoCAAAAi0wkUDnBfgeJyLoDAAAA"
    text .= "a8Bki0wkNESNTG0ARQHJRAHhRDnIfCSLRCQ4RIt0JFBr7TwByEQB8GvAZDnofgxIiwQkg0QkfAGIFAZrRCRAY4PBAZn3+UiLDCS6ZAAAAIPAATnQD0/C"
    text .= "iAQLSIMEJAFIiwQkOYQkeAEAAA+N5/z//0iLRCRwSItMJGBNicREi0wkXEgBwYtEJHhBg8EBQTnBD4WJ/P//i0QkfA8otCSAAAAADyi8JJAAAABEDyiE"
    text .= "JKAAAABEDyiMJLAAAABEDyiUJMAAAABEDyicJNAAAABEDyikJOAAAABEDyisJPAAAABIgcQIAQAAW15fXUFcQV1BXkFfww8fAEGD+jEPjob+//9r/2RF"
    text .= "a+pORDnvfjpFa9JUMdKDRCQ0AUQ51w+fwgFUJFTpYP7//2tEJFRka+1GOegPjiP///9IiwQkxgQDAekW////Dx8ARWvRZGn+tAAAAEE5+n4ZafqWAAAA"
    text .= "QTn6fg6DRCQ4Aekc/v//Dx9AAGvSZEVpyYcAAABEOcoPjgX+//9r9ng58g+fwg+20gFUJFDp8f3//8dEJHwAAAAA6fP+//8="
    FlowerCode := LoadCode(text)
    text := ""
    text .= "8w8e+kFXSI2Cd2IAAEmJ00yNuhM7AABBVkFVQVRMjaLETgAAVVdWU0iD7GhMiYwkyAAAAESLjCTQAAAATImEJMAAAABEi7Qk8AAAAEiJRCQgTIusJPgA"
    text .= "AABHjVQJAUiLvCQAAQAAhckPhKECAACD+QEPhOwGAACD+QIPhK0FAACD+QMPhFYEAABBi0UIQTtFDMdEJDT/////iUQkQA+PNgIAAEyJZCQoRYt9BE2J"
    text .= "7kiJvCQAAQAARYseRTn7D4/7AQAAi2wkQGvFR4lEJDxmkEWLVhxEidP320E52g+MJgIAAESJ0LqrqqqqielFiwZBD6/CRCnRiVwkGEWNSgFEa+FHRIlc"
    text .= "JBBFKdCJ34lsJDhFMe1DjTQ6RIn9SA+vwkUB3EjB6CGDwAGJRCQwDx9AAItEJBCLVCQYRCnQDx9EAABEOcAPjJcAAAA58A+PjwAAAEWLXghFKdNBOcsP"
    text .= "j38AAABFi14MRQHTQTnLfHOD+EZ3boP5RndpTIt8JCBCjRwiQbs3AAAASGPbRYs8n0WF/3QjTItcJChFD74cG4ucJNgAAABEKftBAdu7ZAAAAEE520QP"
    text .= "T9tBideJ+0QPr/oPr99EAftHjTwbRIl8JAhEi3wkMEQ5+0QPTlwkCEUB3WaQg8IBg8ABRDnKD4VR////g8cBg8EBQYPERznXD4Uv////QYnvQ41MrQBE"
    text .= "i1wkEItsJDgByUGLRhBFi0YURInaQYnBRSnZKcKJ6EEPSNFFicFBKelEKcBBD0jBOcIPjrMAAABBicBBwegfRAHA0fgB0GvAZJlB934YRI1AD4nImUH3"
    text .= "+EiDvCTIAAAAAHQmi3wkPEGNFDtIi7wkyAAAAEhj0oA8FwB0DYXAjVADD0nQidDB+AKLfCQ0Ofh+FkiLvCQAAQAAiUQkNESJH4lvBEWLfgRBg8MBRTnf"
    text .= "D40S/v//g0QkQAGLRCRAQTlGDA+N5v3//0iLvCQAAQAAi0QkNIlHCItEJDRIg8RoW15fXUFcQV1BXkFfw0GJ0EHB6B9EAcLR+gHQ6Uj///8xyekF////"
    text .= "RInK99pBOdEPjAMDAABEi4Qk4AAAAEyJfCQYRYnORTHti4Qk4AAAAIucJNgAAADHRCQ0AAAAAEUpyEQrtCTYAAAAQWvQR0GNRAEBRCnLiUQkCIuEJNgA"
    text .= "AACNDBpBjXQBAUGD+EaJTCQoicqJ2ESJRCQ4SIuMJMAAAABBD5fHRIlUJDBMi4QkyAAAAOtZQw++PAhBifmF/3Q/SItsJCBMY9JKjWyVAE0B4oN9AAB0"
    text .= "HEUPvgpCjTxPTGPPwf8fTWnJVlVVVUnB6SBBKfmLvCToAAAARYgKiX0Ag8ABg8IBOcYPhKsAAACD+EZ37UWE/3XoRY0MBk1jyUIPviwJhe10jY08UkyJ"
    text .= "TCQQg+0BRTHSSGP/TAHfRg+2DBdEOdUPhJcAAABFhMl+CEGD6QFGiAwXSYPCAUmD+gN120QPthdEOFcBQQ+fwg+2bwJMi0wkEA+fRCQQRQ+20kIPtjwX"
    text .= "QboCAAAAQDj9fwhED7ZUJBCJ/UGDwgFAhO1Ii2wkGEhj+kUPTtWDRCQ0AUSIVD0A6fz+//9Ei1QkMItMJChEi0QkOIPBR0UB1kGDwAFEOUQkCA+Frf7/"
    text .= "/+kY/v//QYD5HQ+PbP///0GDwQFGiAwX6V////+LhCTgAAAAQbhGAAAAx0QkGAAAAABBvkYAAABEiUQkEEyLbCQghcCLtCTYAAAAi6wk4AAAAA+fwmuM"
    text .= "JOAAAAC5RCuEJOAAAAArjCTYAAAAiFQkNIlMJChEiUQkOIt8JBCLRCQ4KfiJRCQgRInwKfiAfCQ0AA9Fx4t8JBgx24lEJAiLRCQoAfiJRCQwZg8fRAAA"
    text .= "he0PjqAEAACF9g+O+AQAAEWJ8ItUJAhBKdiJ0GvSR0SJwUUx0inoKfFEa8hHic9EAcJBAckJxw+JigQAAEhj0jHASI0MUkwB2UWF0g+FjgQAAMYEAQBI"
    text .= "g8ABSIP4A3XySY0MF0mNBBRFhdIPhCcEAABNY8lHD7YED0SIAUMPtgwMiAhHi1SNAIPDAUWJVJUAg/tHD4Vn////g2wkEAGLRCQQg0QkGEeD+P8PhRv/"
    text .= "///HRCQ0AAAAAOmz/P//xwcAAAAASI2XRAIAAEiNRwTHAAAAAABIg8AIx0D8AAAAAEg5wnXqTI2XHAEAAE2J2UiNtzgCAAAx20SNBFsx0g8fAEEPvoQR"
    text .= "EzsAAIXAdCONiI4AAABEAcBIY8lImINEj/wBQYB8A/8CfgiDBJcBQYMCAUiDwgFBg8ADSIP6R3XCSYPCBIPDR0mDwUdMOdZ1qYuHOAIAAIufPAIAAAHD"
    text .= "A59AAgAAQYnaQSnCQYP6FA+OPv///0G5T+z//0G4sRMAADHJichEic4x7WYPH4QAAAAAAEiD+UaJwg9H1kxj4kcPviQnQYP8AX4UjRRSRAHiSGPSQYB8"
    text .= "E/8CfgODxQGDwEeDxgFBOcB1yg+v641ELQCZQff6OQSPfgOJBI9Ig8EBQYPAAUGDwUdIgfmOAAAAdZLpvf7//4u0JOgAAABEichEi4Qk6AAAAMdEJFAC"
    text .= "AAAAx0QkQMG98P/32Elj0YucJOgAAACDxgHHRCQgAAAAAEgDlCTAAAAAQffYiXQkPESJzkhjyPfWx0QkMAAAAADHRCQ0AAAAAMdEJFjBvfD/iXQkGEyJ"
    text .= "rCT4AAAASIm8JAABAACJRCRERInASIlUJEhJY9I5ww+MyAEAAEQPtkQkUIu8JOAAAACJxUGJw0GD4AEp30SIRCRXi7Qk2AAAAESJXCRcRYnYiZwk6AAA"
    text .= "AEiJVCQIKd5IiUwkEA8fAEQ5RCQwQQ+UwzlsJCAPlMBBhMN0C4B8JFcAD4XzAAAAi0QkREE5wQ+M5gAAAIlsJChMi1wkSESJy0Ux7USJRCQ4RTHkDx9A"
    text .= "AIndSItEJBD33etgDx9EAAD32YnaQYP+AnQOQYP+A4nCidkPRdUPRcgB8QH6g/lGdzGD+kZ3LGvSRwHKSGPSQQ++FBeF0nQbSIuMJPgAAABBg8UBQTnS"
    text .= "D4SEAAAAi1EMQQHUSIPAAUE5wXwlTQ++FANNidBFhdJ06onBQYP+AXWQicKJ6ffa66APH4QAAAAAAEiLRCQIg+sBSQHDOVwkGA+FW////4tsJChEi0Qk"
    text .= "OEGD/Sd+F4N8JFACdC+LRCRARDngRA9N4ESJZCRAQY1AAYPGATlEJDx0O0GJwOnY/v//QotUgfzpdf///4tEJFhBOcR+2IlsJCBBjUABg8YBRIlEJDBE"
    text .= "iWwkNESJZCRYOUQkPHXFRItcJFxIi1QkCI1FAYPHAYucJOgAAABIi0wkEEQ5xXQHicXpWP7//0SJ2IN8JFABdA3HRCRQAQAAAOkc/v//SIu8JAABAACL"
    text .= "RCRYiQeLRCQ0iUcEi0QkMIlHCItEJCCJRwyLRCRAiUcQ6d/4//8PH4AAAAAAxgEAxgAA6eX7//8PH0QAAIX2D49g+///i0QkGInZKfGNFAOLRCQwRI0M"
    text .= "A4tEJCCD+UYPnsFFMdKD+EZBD57CQSHK6V77//+QQ408SUSNBAdNY8BHD7YEA0SIBAFIg8ABSIP4A3Xm6V37//8PH0QAAItUJBBBidjpBvv//w=="
    FieldCode := LoadCode(text)
}

/*
The source of the code above, in C:
(* The flower map, in two parts.
   flowers(): looks at every tile around you and says what stands on it. lab: 0 can't see, 1 white, 2 red, 3 blue. full: 1 eaten to 100 full, 0 can't see.
   k: middle x, y, zoom, cos, sin, height, distance, shift to the side and ahead of the nearest flower, 1/14, 1, window scale in percent. Both are (2r+1)^2. *)
API int flowers(const unsigned*px,int pitch,int W,int H,const double*k,int r,signed char*lab,signed char*full){
  int seen=0,w=2*r+1;double one=k[10];int u=(int)k[11];
  int q1=262*u/100,q2=480*u/100,m1=W-200*u/100,m2=380*u/100,m3=580*u/100,n1=W-360*u/100,n2=H-210*u/100,h1=H-112*u/100,h2=W/2-270*u/100,h3=W/2+230*u/100,top=100*u/100;
  for(int j=-r;j<=r;j++)for(int i=-r;i<=r;i++){
    int at=(j+r)*w+i+r;lab[at]=0;full[at]=0;int white=0,red=0,blue=0,green=0,blank=0,vivid=0,n=0;
    for(int b=0;b<7;b++){double ah=j+k[8]+(2*b-6)*k[9],D=k[6]+ah,z=D*k[3]+k[5]*k[4];if(z<one)continue;
      int y=(int)(k[1]+k[2]*(k[5]*k[3]-D*k[4])/z);if(y<top||y>=H-8)continue;
      for(int a=0;a<7;a++){double sd=i+k[7]+(2*a-6)*k[9];int x=(int)(k[0]+k[2]*sd/z);if(x<4||x>=W-4)continue;
        if((x<q1&&y<q2)||(x>m1&&y>m2&&y<m3)||(x>n1&&y>n2)||(y>h1&&x>h2&&x<h3))continue;
        unsigned c=px[y*pitch+x];int R=c>>16&255,G=c>>8&255,B=c&255,hi=R>G?R:G,lo=R<G?R:G;if(B>hi)hi=B;if(B<lo)lo=B;n++;
        if(G*100>R*125&&G*100>B*115){green++;if((hi-lo)*100>hi*45)vivid++;}
        else if(hi<50);
        else if(lo*100>hi*78){white++;if(lo*100>hi*84)blank++;}
        else if(R*100>G*180&&R*100>B*150)red++;
        else if(B*100>R*135&&B*100>G*120)blue++;}}
    if(n<44)continue;
    if(green*100>=n*30){int m=white,l=1;if(red>m){m=red;l=2;}if(blue>m){m=blue;l=3;}
      if(m*100>=n*6&&(green+white+red+blue)*100>n*60){lab[at]=l;seen++;}
      int f=1+vivid*99/(green+white+1);full[at]=f>100?100:f;}
    else if(blank*100>n*70)full[at]=1;}
  return seen;}
(* field(): the map itself. d: 71 x 71 tiles, 3 counts each, then what stands there, how full it was, and when we saw that (seconds).
   op 0: put what we see into the map, the tile under the bear is a, b. op 1: where does it fit best? around a, b, up to c tiles off, turned e quarters.
   out: points, tiles, dx, dy, and the best points anywhere else. t: points for the same white, red, blue, and for a wrong one.
   op 2: how many sure flowers in every column and row (only white ones don't count), and of every kind. op 3: move the whole map by a, b.
   op 4: the best place to farm. a: now, t: left, right, bottom, top, from x, from y, tiles you get in a second * 10, half size of a place. *)
#define M 71
API int field(int op,signed char*d,const signed char*lab,const signed char*full,int r,int a,int b,int c,int e,const int*t,int*out){
  signed char*map=d+M*M*3,*fu=map+M*M;int*when=(int*)(fu+M*M+2);int w=2*r+1;
  if(op==0){int n=0;
    for(int j=-r;j<=r;j++)for(int i=-r;i<=r;i++){int X=a+i,Y=b+j,at=(j+r)*w+i+r;if(X<0||Y<0||X>=M||Y>=M)continue;int q=Y*M+X;
      int l=lab[at];if(l){signed char*k=d+q*3;for(int z=0;z<3;z++){if(z==l-1){if(k[z]<30)k[z]++;}else if(k[z]>0)k[z]--;}
        int s=0;if(k[1]>k[s])s=1;if(k[2]>k[s])s=2;map[q]=k[s]>0?s+1:0;n++;}
      int f=full[at];if(f){if(!when[q])fu[q]=f;else fu[q]=(fu[q]*2+f)/3;when[q]=c;}}
    return n;}
  if(op==1){int best=-999999,n1=0,bx=0,by=0,next=-999999;
    for(int pass=0;pass<2;pass++)for(int dy=-c;dy<=c;dy++)for(int dx=-c;dx<=c;dx++){if(pass&&dx==bx&&dy==by)continue;
      int s=0,n=0;
      for(int j=-r;j<=r;j++)for(int i=-r;i<=r;i++){int l=lab[(j+r)*w+i+r];if(!l)continue;
        int X=i,Y=j;if(e==1){X=j;Y=-i;}else if(e==2){X=-i;Y=-j;}else if(e==3){X=-j;Y=i;}
        X+=a+dx;Y+=b+dy;if(X<0||Y<0||X>=M||Y>=M)continue;int q=map[Y*M+X];if(!q)continue;n++;s+=q!=l?t[3]:t[l-1];}
      if(n<40)continue;
      if(!pass){if(s>best){best=s;n1=n;bx=dx;by=dy;}}else if(s>next)next=s;}
    out[0]=best;out[1]=n1;out[2]=bx;out[3]=by;out[4]=next;return n1;}
  if(op==2){for(int i=0;i<2*M+3;i++)out[i]=0;
    for(int y=0;y<M;y++)for(int x=0;x<M;x++){int q=y*M+x,m=map[q];if(!m)continue;out[2*M+m-1]++;if(d[q*3+m-1]>=3){out[x]++;out[M+y]++;}}
    (* snow is only white, a real row has its share of color *)
    int all=out[2*M]+out[2*M+1]+out[2*M+2],bright=all-out[2*M];
    if(bright>20)for(int l=0;l<2*M;l++){int c9=0;for(int z=0;z<M;z++){int q=l<M?z*M+l:(l-M)*M+z,m=map[q];if(m>1&&d[q*3+m-1]>=3)c9++;}
      int most=c9*2*all/bright;if(out[l]>most)out[l]=most;}
    return 0;}
  if(op==3){for(int yy=0;yy<M;yy++)for(int xx=0;xx<M;xx++){int y=b>0?M-1-yy:yy,x=a>0?M-1-xx:xx,X=x-a,Y=y-b,q=y*M+x,p=Y*M+X,in=X>=0&&Y>=0&&X<M&&Y<M;
      for(int z=0;z<3;z++)d[q*3+z]=in?d[p*3+z]:0;map[q]=in?map[p]:0;fu[q]=in?fu[p]:0;when[q]=in?when[p]:0;}
    return 0;}
  int best=-1;
  for(int y=t[2];y<=t[3];y++)for(int x=t[0];x<=t[1];x++){int s=0,h=t[7];
    for(int j=-h;j<=h;j++)for(int i=-h;i<=h;i++){int X=x+i,Y=y+j;if(X<t[0]-h||X>t[1]+h||Y<t[2]-h||Y>t[3]+h||X<0||Y<0||X>=M||Y>=M)continue;int q=Y*M+X;
      int v=when[q]?fu[q]+(a-when[q]):55;if(v>100)v=100;s+=v*(i*i+j*j<=h*h/3+1?2:1);}
    int p=x-t[4],o=y-t[5];if(p<0)p=-p;if(o<0)o=-o;int far=p>o?p+o/2:o+p/2;s=s*10/(15+far*100/t[6]);
    if(full&&full[y*M+x])s/=4;
    if(s>best){best=s;out[0]=x;out[1]=y;}}
  out[2]=best;return best;}
*/
