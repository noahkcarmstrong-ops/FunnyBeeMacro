; The settings in the tabs: what there is, and what each one does. Every row here changes how it plays, nothing is for show.
global SETTING_TABS := ["Farm", "Quests", "You", "Tokens", "Safety", "Screen"]
global OPTION_DEFAULTS := Map("Bees", "", "SpeedMode", "Auto", "Field2", "None", "Field3", "None", "SwitchMinutes", 20, "SellAt", 95, "GoHome", "Fastest"
    , "Tokens", "All", "Reach", "Whole zone", "Favorite", "None", "Mobs", "Dodge", "LeaveAt", 45, "Deadly", "Leave", "LostReset", "On"
    , "ChamZone", "On", "ChamTokens", "On", "ChamMobs", "On", "Theme", "Liquid Glass", "HiveNr", "")
OptionRows() => [
    {tab: "Farm", key: "Quest", label: "Quest is on", hint: "click: stop it", act: () => PickQuest("Off"), show: (*) => !NoQuest()},
    {tab: "Farm", key: "Field", label: "Zone", list: FIELDS},
    {tab: "Farm", key: "Field2", label: "Second zone", list: 0},
    {tab: "Farm", key: "Field3", label: "Third zone", list: 0},
    {tab: "Farm", key: "SwitchMinutes", label: "Switch after", hint: "minutes", show: (*) => S["Field2"] != "None" || S["Field3"] != "None"},
    {tab: "Farm", key: "Pattern", label: "Pattern", list: PATTERNS},
    {tab: "Farm", key: "Goal", label: "Goal", list: GOALS},
    {tab: "Farm", key: "GoalAmount", label: "Goal number", hint: "", show: (*) => S["Goal"] != GOALS[1]},
    {tab: "Farm", key: "SellAt", label: "Sell at", hint: "% full"},
    {tab: "You", key: "Bees", label: "Your bees", hint: "in your hive"},
    {tab: "You", key: "HiveNr", label: "Your hive", hint: "click to pick it", act: () => OpenTab("Hive")},
    {tab: "You", key: "SpeedMode", label: "Movespeed", list: ["Auto", "I type it"]},
    {tab: "You", key: "Speed", label: "Your speed", hint: "see System", show: (*) => S["SpeedMode"] != "Auto"},
    {tab: "You", key: "Glider", label: "Glider", list: ["Glider", "Parachute", "None"]},
    {tab: "You", key: "Sprinkler", label: "Sprinkler", list: ["Basic (1)", "Silver (2)", "Golden (3)", "Diamond (4)", "Supreme (1)", "None"]},
    {tab: "You", key: "SprinklerKey", label: "Sprinkler key", hint: "hotbar slot"},
    {tab: "You", key: "Travel", label: "Going there", list: ["Smart", "Walk only"]},
    {tab: "You", key: "GoHome", label: "Going home", list: ["Fastest", "Walk only"]},
    {tab: "You", key: "Server", label: "Your server", hint: "private link", act: PasteServer},
    {tab: "Tokens", key: "Tokens", label: "Tokens", list: ["All", "Best only", "Don't chase"]},
    {tab: "Tokens", key: "Reach", label: "How far", list: ["Whole zone", "Close by", "Very close"], show: (*) => S["Tokens"] != "Don't chase"},
    {tab: "Tokens", key: "Favorite", label: "Favorite", list: ["None", "Honey", "Haste", "Focus", "Bomb", "Tabby"], show: (*) => S["Tokens"] != "Don't chase"},
    {tab: "Safety", key: "Mobs", label: "Mobs", list: ["Dodge", "Ignore"]},
    {tab: "Safety", key: "Deadly", label: "Boss mobs", list: ["Leave", "Stay"]},
    {tab: "Safety", key: "LeaveAt", label: "Leave at", hint: "% health"},
    {tab: "Safety", key: "LostReset", label: "Reset if lost", list: ["On", "Off"]},
    {tab: "Safety", key: "Night", label: "Never stop", list: ["On", "Off"]},
    {tab: "Safety", key: "ConvertMinutes", label: "At hive max", hint: "minutes"},
    {tab: "Safety", key: "MaxHours", label: "Stop after", hint: "hours"},
    {tab: "Screen", key: "Theme", label: "Theme", list: THEMES},
    {tab: "Screen", key: "Chams", label: "ESP  F6", list: ["Off", "On"]},
    {tab: "Screen", key: "ChamZone", label: "Zone outline", list: ["On", "Off"], show: (*) => S["Chams"] = "On"},
    {tab: "Screen", key: "ChamTokens", label: "Token rings", list: ["On", "Off"], show: (*) => S["Chams"] = "On"},
    {tab: "Screen", key: "ChamMobs", label: "Mob boxes", list: ["On", "Off"], show: (*) => S["Chams"] = "On"},
    {tab: "Screen", key: "HudCorner", label: "Info box", list: ["Bottom right", "Bottom left", "Top left", "Top right"]}]
TabHint() => Map("Quests", QuestFoot(), "You", "Your account, so it knows what you can do", "Pick", "Click a zone to pick it", "Hive", MyHive() ? "Yours is number " MyHive() : "Click the one that is yours", "Tokens", "What it runs after"
    , "Safety", "When it dodges, leaves or resets", "Screen", "What you see while it works")[Ui.tab]

; How many bees you have decides which zones it may go to. 0: you didn't say
MyBees() => IsNumber(S["Bees"]) ? Integer(S["Bees"]) : 0
CanEnter(field) => !MyBees() || PLACES[field].bees <= MyBees()
ZoneList(key) {
    list := key = "Field" ? [] : ["None"]
    for name in FIELDS
        if CanEnter(name)
            list.Push(name)
    return list
}
; Nonsense in a number box becomes the closest number that works
FixNumber(key) {
    static limits := Map("Bees", [1, 50], "Speed", [14, 80], "SwitchMinutes", [1, 600], "SellAt", [5, 100], "ConvertMinutes", [1, 60], "LeaveAt", [10, 90], "MaxHours", [0.1, 999], "SprinklerKey", [0, 9])
    if !limits.Has(key)
        return
    if !IsNumber(S[key])
        S[key] := key = "Bees" ? "" : OPTION_DEFAULTS.Has(key) ? OPTION_DEFAULTS[key] : key = "Speed" ? 28 : key = "ConvertMinutes" ? 10 : key = "MaxHours" ? 8 : 1
    if IsNumber(S[key])
        S[key] := Max(limits[key][1], Min(limits[key][2], Number(S[key])))
    if (key = "Bees" && MyBees()) {
        IniWrite MyBees(), INI, "App", "bees"
        for k in ["Field", "Field2", "Field3"]
            if (PLACES.Has(S[k]) && !CanEnter(S[k])) {
                Tell(S[k] " needs " PLACES[S[k]].bees " bees, so I picked another one.")
                SlideTo(k, k = "Field" ? "Strawberry" : "None")
                if (k = "Field" && !CanEnter("Strawberry"))
                    SlideTo(k, "Sunflower")
            }
    }
    if (key = "Speed")
        SetSpeed()
    if (key = "SellAt" && !Tour.list.Length)
        global SELL_AT := SellAt()
    SetTimer(SaveSettings, -700)
}
SellAt() => IsNumber(S["SellAt"]) ? Max(5, Min(100, Number(S["SellAt"]))) : 95
; Your private server: copy its link, click the button. Clicking again forgets it
PasteServer() {
    if (S["Server"] != "")
        S["Server"] := "", Tell("Forgot your server. It joins public ones again.")
    else if (A_Clipboard ~= "i)roblox\.com/\S*(privateServerLinkCode=|share\?code=)")
        S["Server"] := Trim(A_Clipboard), Tell("Saved. When it has to join again, it goes to your own server.")
    else
        Tell("Copy the link of your private server first, then click this.")
    SetTimer(SaveSettings, -700), Wake()
}

; ---- more zones, one after the other. It only switches at the hive, so no bag gets cut short
global Turns := {at: 0, i: 1}
TurnList() {
    list := [S["Field"]]
    for k in ["Field2", "Field3"]
        if (PLACES.Has(S[k]) && CanEnter(S[k]) && S[k] != S["Field"])
            list.Push(S[k])
    return list
}
TurnField() => (list := TurnList(), list[Mod(Turns.i - 1, list.Length) + 1])
NextTurn() {
    if !Turns.at
        Turns.at := A_TickCount
    if (TurnList().Length < 2 || A_TickCount - Turns.at < S["SwitchMinutes"] * 60000)
        return
    Turns.i++, Turns.at := A_TickCount
    Log("Switching to " TurnField())
}
; What a token is worth to you
TokenWorth(kind) => WORTH[kind] * (S["Favorite"] != "None" && InStr(kind, S["Favorite"]) ? 3 : 1)
WantsToken(kind, dist) => S["Tokens"] != "Don't chase" && (S["Tokens"] = "All" || WORTH[kind] >= 2 || kind = S["Favorite"])
    && dist <= (S["Reach"] = "Very close" ? 6 : S["Reach"] = "Close by" ? 11 : 99)

; ---- My hive: real pictures of the six hives in a row, like you see them in the game when you face them, with the cannon on the right. It
; counts for the server you're on, because in another one you get another hive
global HivePage := {cards: [], none: 0, back: 0}
BuildHivePage() {
    loop 6
        b := AddBtn("", 0, 0, PickHive.Bind(7 - A_Index), "hive"), b.tab := "Hive", b.n := 7 - A_Index, HivePage.cards.Push(b)
    HivePage.none := AddBtn("I don't know", 0, 0, PickHive.Bind(0), "chip"), HivePage.none.tab := "Hive"
    HivePage.back := AddBtn("Back", 0, 0, () => OpenTab("You"), "chip"), HivePage.back.tab := "Hive"
}
PickHive(n) {
    if (GameId() = "")
        return Tell("Open Roblox first. You get another hive in every server.")
    global HiveHint := {id: "", n: 0, sure: 0}
    ForgetHive(), NoteHive(n), IniWrite(n, INI, "Hive", "slot"), Log(n ? "You said your hive is number " n : "You don't know which hive is yours")
    MyHive(true), OpenTab("You")
}
; Its number in this server, 0 when nobody knows. Looked up once a second, because the menu asks for every picture
MyHive(now := false) {
    static n := 0, at := -9999
    if (now || A_TickCount - at > 1000) {
        at := A_TickCount, v := OwnsHive() ? IniRead(INI, "Hive", "slot", 0) : 0
        n := IsInteger(v) && v >= 1 && v <= 6 ? Integer(v) : 0
    }
    return n
}
HiveSig() {
    s1 := "hive" MyHive() " " Looks(HivePage.none) Looks(HivePage.back)
    for b in HivePage.cards
        s1 .= Looks(b)
    return s1
}
PaintHivePage(gfx, y, a) {
    Write_(gfx, "Which hive is yours?", 16, y, 220, 27, 15, 0x1F2A30, a, 0), PaintBtn(gfx, HivePage.back, 288, y, 58, 25, 11, a)
    top := y + 38, mine := MyHive()
    for b in HivePage.cards {
        x := 11 + (A_Index - 1) * 48.5, b.x := x, b.y := top, b.w := 48, b.h := 74, on := mine = b.n
        RoundBox(gfx, on ? 0x2FCB5A : b.hot.v > 0.05 ? 0xFF9D14 : 0xCDBB36, x, top - 2, 47.5, 78, 8, on ? a : a * (0.35 + 0.65 * b.hot.v))
        if (pic := Picture("hive"))
            DrawPicture(gfx, pic, x + 1.5, top, 44.5, 74, a)
        Write_(gfx, String(b.n), x + 1, top + 45, 44, 22, 17, on ? 0x0F8A3A : 0x141619, a)        ; on the white of the pad
    }
    if (pic := Picture("cannon"))
        DrawPicture(gfx, pic, 303.5, top, 44.5, 74, a)
    Write_(gfx, "cannon", 300, top + 77, 52, 14, 10, 0x6B5E10, a)
    Write_(gfx, "This is how you see them when you face the hives.", 16, top + 92, 328, 16, 11, 0x1F2A30, a, 0)
    Write_(gfx, "Number 1 is the one next to the cannon.", 16, top + 107, 328, 16, 11, 0x1F2A30, a, 0)
    PaintBtn(gfx, HivePage.none, 16, top + 130, 110, 25, 11, a)
}
