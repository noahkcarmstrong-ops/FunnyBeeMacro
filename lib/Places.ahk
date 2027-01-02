; What every kind of quest task needs, and the free places to visit for some of them: the Wealth Clock,
; the dispensers and the field boosters. Routes come from Natro Macro (GPL-3.0; path author: noobyguy).
; Kinds checked on the Bee Swarm wiki in December 2026, see each part.

; ---------------------------------------------------------------- the free places
; word: has to be in the prompt before E gets pressed. wait: minutes until it works again. club: only for members
; of the Bee Swarm Simulator Club group. slot: starts at your hive, not on the ramp. Steps are the same as in Map.ahk.
; "cannon" gets in the red cannon first. The Glue Dispenser isn't here, because getting in costs a gumdrop.
global RED_HQ := ["sa 67.5", "turn 4", "w 31.5", "a 9", "s 9", "a 58.5", "w 49.5"]
global BLUE_HQ := ["sa 88.875", "a 27", "wait 50", "turn -2"]
global SPOTS := Map(
    "Wealth Clock", {word: "Clock", wait: 60, path: ["sa 44.75", "a 28", "s 10", "a 6", "sa 12", "wait 500", "d 1.5", "w 12.2", "a 14"
        , "sd 1.5", "s 15", "a 7.5", "wait 500", "d 1.75", "w 4", "a 22.5", "turn -2", "w 40", "s 1", "d 20", "w 5", "a 16", "w 15"]},
    "Honey Dispenser", {word: "Dispenser", wait: 60, club: true, slot: true, path: []},
    "Treat Dispenser", {word: "Dispenser", wait: 60, club: true, path: ["sa 67.5", "turn 4", "w 30", "wd 20", "turn 2", "w 43.5", "d 16"
        , "down w", "wait 200", "jump 100", "wait 800", "up w", "turn -2", "w 29.25", "wa 17", "w 3"]},
    "Blueberry Dispenser", {word: "Dispenser", wait: 240, club: true, path: Join(BLUE_HQ, ["w 30", "wd 11.5", "d 2"])},
    "Strawberry Dispenser", {word: "Dispenser", wait: 240, club: true, path: Join(RED_HQ, ["a 20.25", "turn 4", "w 60.75", "turn 2", "s 9", "sd 15.75"
        , "a 30", "w 36", "a 28", "d 5", "s 3.5", "a 23.5", "s 3", "d 10", "a 3", "s 8"])},
    "Coconut Dispenser", {word: "Dispenser", wait: 240, path: ["down d", "jump 100", "go 2", "down w", "go 1.8", "up w", "go 30", "up d", "jump 300", "d 4", "w 5", "d 3"
        , "jump 300", "w 6", "wa 2", "w 8", "down w", "down d", "go 11", "up d", "jump 200", "wait 1100", "jump 200", "go 4", "up w", "turn -1", "w 30", "wait 100", "turn 1", "a 15.7", "w 8"]},
    "Royal Jelly Dispenser", {word: "Free", wait: 1320, glider: true, path: ["cannon", "fire", "down a", "wait 750", "glide", "wait 2250", "down w", "wait 1000", "up a", "wait 1000", "up w", "wait 2000", "w 13"]},
    "Blue Field Booster", {word: "Boost", wait: 45, path: Join(BLUE_HQ, ["w 50", "jump 100", "w 6", "d 5", "sd 9", "d 4", "a 2", "s 21", "wa 3.4", "a 16"])},
    "Red Field Booster", {word: "Boost", wait: 45, path: Join(RED_HQ, ["a 20.25", "turn 4", "w 60.75", "turn 2", "s 9", "sd 15.75", "a 29.7", "w 11.25", "a 13.5"])},
    "Field Booster", {word: "Boost", wait: 45, path: ["cannon", "fire", "wait 3000", "d 40.5"]}     ; the one by the Mountain Top shop
)
global SpotSkip := Map()                ; places we couldn't reach in this run

UnixNow() => DateDiff(A_NowUTC, "19700101000000", "Seconds")
SpotWait(name) => Max(0, Integer(IniRead(INI, "Places", name, 0)) - UnixNow())     ; seconds until it works again
SpotRest(name, seconds) => IniWrite(UnixNow() + Round(seconds), INI, "Places", name)
; Why the macro can't use a place, or "" if it can.
SpotProblem(name) {
    if !Extras()
        return "press Do my quests and I'll try it"
    spot := SPOTS[name]
    if (spot.HasProp("club") && IniRead(INI, "Settings", "Club", 0) != "1")
        return "only for members of the Bee Swarm Club group. If you're in it, put Club=1 under [Settings] in settings.ini"
    if (spot.HasProp("glider") && S["Glider"] != "Glider")
        return "needs a Glider to get there"
    return SpotSkip.Has(name) && SpotSkip[name] = Stat.start ? "I couldn't get to it" : ""
}
SpotMinutes(t) => (SpotWait(t.place) / 60) + Max(0, t.need - t.have - 1) * SPOTS[t.place].wait
; Called at the hive with an empty bag. Goes to one free place a quest asks for, if it's ready. Returns true if
; it went somewhere: the next trip then starts from the hive again.
VisitSpot() {
    if !Quest.on
        return false
    for t in Quest.tasks {
        if (t.kind != "place" || t.pct >= 100 || SpotProblem(t.place) != "" || SpotWait(t.place) > 0)
            continue
        if (SPOTS[t.place].HasProp("slot") && !HiveKnown())
            continue
        if (PollenPct() >= 1 || !AtHive())      ; getting back is a reset, and that empties the bag
            return false
        return GoToSpotPlace(t.place)
    }
    return false
}
GoToSpotPlace(name) {
    global AtHome := false, Here := 0
    static misses := Map()
    spot := SPOTS[name], went := true
    Status("Going to the " name)
    CheckSpeed()
    if spot.HasProp("slot")
        NextToHives()
    else {
        GoToRamp()
        steps := spot.path.Clone()
        if (steps[1] = "cannon")
            steps.RemoveAt(1), went := GetInCannon()
        if went
            RunSteps(steps)
    }
    FinishTurn(), Steer(""), Wait(400)
    if (went && PressSpot(name)) {
        misses[name] := 0
        return true
    }
    misses[name] := (misses.Has(name) ? misses[name] : 0) + 1
    Snapshot("no-" StrReplace(name, " ", "-"))
    Log("Didn't reach the " name ", try " misses[name])
    if (misses[name] >= 2)
        SpotSkip[name] := Stat.start, misses[name] := 0
    return true
}
; The Honey Dispenser is at the left end of the hives, so how far depends on which hive is yours.
HiveKnown() {                           ; not measured yet: a normal trip does that first
    global HiveTiles
    if (!HiveTiles && IniRead(INI, "Hive", "game", "") = WinGetPID(S["Target"]))
        HiveTiles := Number(IniRead(INI, "Hive", "tiles", 0))
    return HiveTiles > 0
}
NextToHives() {
    global RouteCam := Cam
    hive := Min(6, Max(1, Round((HiveTiles + 4) / 9.2)))
    Move("w", 1), Move("a", 9.2 * (7 - hive) + 10), Move("sd", 2), Move("s", 2)
}
; Presses E once, but only when the prompt says it's the right place and nothing about paying.
PressSpot(name) {
    loop 5 {
        if SeesPrompt("e_button")
            break
        if (A_Index = 5)
            return false
        Wait(400)
    }
    bmp := Grab(windowX + windowWidth // 2 - 200 "|" windowY + offsetY + 40 "|420|75"), text := ""
    try for line in OcrLines(bmp, 0)
        text .= line.text " "
    Gdip_DisposeImage(bmp)
    Log("The prompt at the " name " says: " text)
    answer := SpotPrompt(name, text)
    if (answer = "no")
        return false
    if IsNumber(answer) {               ; still counting down
        SpotRest(name, answer)
        return true
    }
    Tap("e", 100), Wait(1000)
    SpotRest(name, SPOTS[name].wait * 60 + 30)
    Status("Used the " name), Snapshot("used-" StrReplace(name, " ", "-"))
    return true
}
; "yes" to press E, "no" to leave it alone, or the seconds left when it shows a countdown.
SpotPrompt(name, text) {
    if (RegExMatch(text, "i)ticket|\bbuy|purchase|\bcost|\bpay\b|robux|donate|\bspend|\bjoin\b") || Near(text, "Ticket") <= 1)
        return "no"
    if (Near(text, SPOTS[name].word) > 1)
        return "no"
    if RegExMatch(text, "(?:(\d+):)?(\d{1,2}):(\d\d)", &m)
        return Integer("0" m[1]) * 3600 + Integer(m[2]) * 60 + Integer(m[3]) + 5
    return "yes"
}

; ---------------------------------------------------------------- what a task needs
; Nectar only comes from planters (wiki: Nectar), so these are for your own planter.
global NECTARS := Map("Comforting", "Dandelion, Bamboo or Pine Tree", "Motivating", "Mushroom, Spider, Stump or Rose"
    , "Satisfying", "Sunflower, Pineapple or Pumpkin", "Refreshing", "Blue Flower, Strawberry or Coconut"
    , "Invigorating", "Clover, Cactus, Mountain Top or Pepper")
; Items that drop as tokens while you farm there (wiki: the field pages)
global DROPS := Map("Strawberr", "Strawberry", "Blueberr", "Blue Flower", "Sunflower Seed", "Sunflower", "Pineapple", "Pineapple")
; Tasks that start with these words are always yours.
global YOURS := Map("Feed", "feeds your items to bees", "Craft", "uses up your items", "Raise", "uses up your treats", "Hatch", "uses up your eggs"
    , "Obtain", "you have to get this yourself", "Discover", "hatch new kinds of bees", "Donate", "gives away your items", "Talk", "go talk to them", "Ask", "go talk to them"
    , "Give", "gives away your items", "Deliver", "bring the presents yourself", "Open", "find these yourself", "Share", "gives away your items", "Equip", "change your gear yourself"
    , "Purchase", "costs you something", "Buy", "costs you something", "Match", "play Memory Match yourself", "Play", "play this yourself", "Put", "do this yourself"
    , "Admire", "visit this yourself", "Check", "visit this yourself", "Gander", "visit this yourself", "Dig", "visit this yourself", "Summon", "costs items to summon"
    , "Activate", "costs items or tickets", "Chase", "only at night, do this yourself", "Capture", "do this yourself", "Stick", "uses up your stickers", "Plant", "place your planters yourself"
    , "Harvest", "harvest your planters yourself", "Find", "find these yourself", "Earn", "earn and claim badges yourself", "Decorate", "do this yourself")
; Mobs that can't be done by standing in a field (wiki: Mobs)
global TOUGH := Map("Puffshroom", "shake puffshrooms loose with your planters", "Vicious Bee", "find its spike at night", "King Beetle", "he lives in his own lair"
    , "Tunnel Bear", "he lives in his own tunnel", "Commando Chick", "he lives in his own hideout", "Coconut Crab", "a boss you have to fight yourself"
    , "Stump Snail", "takes hours, fight it yourself", "Windy Bee", "a boss you have to fight yourself", "Snowbear", "costs items to summon"
    , "Stick Bug", "start the challenge yourself", "Zombie", "only in the Retro Swarm Challenge", "Brick Bloom", "only in the Retro Swarm Challenge")
; Where tokens can come from that isn't normal farming
global SOURCES := Map("Planter", "needs your planters", "Sprout", "needs a sprout to grow", "Fireflies", "only at night, do this yourself", "Honeystorm", "needs a honeystorm"
    , "Windy Bee", "a boss you have to fight yourself", "Gingerbread", "a Beesmas thing, get these yourself", "Snowflake", "a Beesmas thing, get these yourself"
    , "Stocking", "visit this yourself", "Wreath", "visit this yourself", "Festive Gift", "do this yourself", "Gift Box", "find these yourself", "Falling", "catch these yourself", "Meteor", "catch these yourself"
    , "Sticker", "find stickers yourself", "Plastic Egg", "find these yourself", "[Brick]", "only in the Retro Swarm Challenge", "Brick Token", "only in the Retro Swarm Challenge", "Hub Field", "I don't farm in the hub"
    , "Honeysuckle", "do this yourself", "Jelly Bean", "do this yourself", "Puffshroom", "shake puffshrooms loose with your planters")

; Words the text reader often gets wrong ("Polten", "Whlte")
FixWords(text) {
    text := RegExReplace(text, "\bP[oO0][lt1I|]{2}[eoc][nm]\b", "Pollen")
    text := RegExReplace(text, "(?<=[\d]) [oO]{3}\b", " 000")      ; "220 OOO"
    text := RegExReplace(text, "i)\bWh[l1I|]te\b", "White")
    text := RegExReplace(text, "i)\bB[1I|]ue\b", "Blue")
    text := RegExReplace(text, "\b[GC6][oO0]{2}\b(?=\W+(from|on|in|\d|$))|(?<=\s)[GC][oO0]{2}\b", "Goo")
    return text
}
Says(text, word) => Near(text, word) <= (StrLen(word) >= 10 ? 2 : StrLen(word) >= 5 ? 1 : 0)
; The field a text names, or "".
NamedField(text) {
    found := "", best := 2
    for f in FIELDS {
        off := Near(text, f " " (f = "Pineapple" || f = "Pumpkin" || f = "Pepper" ? "Patch" : f = "Pine Tree" ? "Forest" : "Field"))
        if (off < best)
            best := off, found := f
    }
    return found
}
; Handles every kind of task that isn't plain pollen, petals or a normal mob. Returns true when ReadTask is done.
; t.why says why the player has to do it. It only counts while t.kind is "".
SortTask(t, text) {
    t.why := RegExMatch(text, "i)^\W*\w+ \d+ \w{0,3}\W*$") ? "I couldn't read all of it" : "I don't know this kind of task"
    mine := (why) => (t.why := why, true)               ; the player has to
    farm := (where*) => (t.kind := "pollen", t.fields := where, true)
    if RegExMatch(text, "i)stacks? of")     ; they come by themselves while farming
        return farm()
    if RegExMatch(text, "i)bees? to level")
        return mine("feed your bees for this")
    if RegExMatch(text, "i)anomal|lobs?\b|beams")
        return mine("do this yourself")
    if RegExMatch(text, "i)retro|hive combo|\bround \d|robo.{0,6}challenge")
        return mine("only in a challenge you play yourself")
    verb := RegExReplace(StrSplit(Trim(text), " ")[1], "[^A-Za-z]")
    first := (word) => verb = word || (StrLen(word) > 4 && Near(verb, word) <= 1 && Abs(StrLen(verb) - StrLen(word)) <= 1)

    if !first("Defeat") {               ; "Use the Blue Field Booster 5 Times"
        best := 3, found := ""
        for name in SPOTS {
            off := Near(text, name)
            if (off < best || off = best && StrLen(name) > StrLen(found))
                best := off, found := name
        }
        if (found = "Field Booster" && Near(text, "the Field Booster") > 2)     ; it says a color, just not clearly
            for name in ["Red Field Booster", "Blue Field Booster"]
                if (Near(text, name) <= 2)
                    found := name
        if (Near(text, "Glue Dispenser") <= 1)
            return mine("getting in uses up a gumdrop")
        if (found != "" && best <= (found = "Field Booster" ? 1 : 2)) {
            if ((problem := SpotProblem(found)) != "")
                return mine(problem)
            t.kind := "place", t.place := found
            return true
        }
    }
    if first("Use")
        return mine(RegExMatch(text, "i)portal|cannon|teleporter") ? "use this yourself" : RegExMatch(text, "i)machine|samovar|printer|memory match") ? "visit this yourself" : "uses up your items")
    if !RegExMatch(verb, "i)^(Catch|Collect|Pop|Get|Make|Reach|Spawn|Gather|Defeat)$") {
        best := 9, reason := ""
        for word, why in YOURS
            if (first(word) && Near(verb, word) < best)
                best := Near(verb, word), reason := why
        if (reason != "")
            return mine(reason)
    }
    if first("Convert")                 ; "Convert 4,000 Pollen at the Hive": any pollen, it's made into honey anyway
        return farm()
    if first("Complete")
        return mine(Says(text, "Conversion Link") ? "I don't know how these work" : "do this yourself")
    if (RegExMatch(text, "i)\bants?\b") && !Says(text, "Tokens from Rhino"))
        t.why := "needs an Ant Pass"
    if first("Defeat") {
        for name, why in TOUGH
            if (Near(text, name) <= 1)
                return mine(why)
        if Says(text, "Aphid")          ; they jump out of leaves now and then, in almost every field
            return farm()
        if RegExMatch(text, "i)\b(mobs?|monsters?|bugs?)\b") {
            t.kind := "mob", t.mob := "Any mob", t.fields := MOBS["Any mob"].fields
            return true
        }
        return false                    ; the mobs in the fields
    }
    if RegExMatch(text, "i)\bant (field|challenge)")
        return true
    if (Near(text, "Nectar") <= 1) {
        for name, where in NECTARS
            if (Near(text, name) <= 2)
                return mine("comes from planters. Put one in " where)
        return mine("comes from planters")
    }
    for name, why in SOURCES
        if (Says(text, name) && !(name = "Planter" && Says(text, "Plant Extract")))
            return mine(why)
    if RegExMatch(text, "i)\bwith (the|a|an|your) ")
        return mine("hold that tool yourself")
    if RegExMatch(text, "i)petal|bloom") {
        if ((f := NamedField(text)) = "")
            return false                ; by color
        t.petals := true
        return farm(f)
    }
    if (Near(text, "Pollen") <= 1)
        return false
    if RegExMatch(text, "i)\bgoo\b") {  ; every goo flower counts, but it needs a Gummy Bee
        t.goo := true, f := NamedField(text), farm()
        if (f != "")
            t.fields := [f]
        else if RegExMatch(text, "i)\b(red|blue|white)\b", &m)
            t.color := StrTitle(m[1])
        return true
    }
    if (Says(text, "Leaves") || Says(text, "Bubbles") || Says(text, "Flames"))      ; all of these happen while farming
        return farm()
    if Says(text, "from") {             ; "Collect 25 Tokens from Ladybugs"
        for mob, info in MOBS
            if (Near(text, mob) <= (StrLen(mob) > 5 ? 2 : 1) && NamedField(text) = "") {
                t.kind := "mob", t.mob := mob, t.fields := info.fields
                return true
            }
    }
    for item, where in DROPS
        if (Near(text, item) <= 1 && NamedField(text) = "")
            return farm(where)
    if (RegExMatch(text, "i)token|honey\b") && (f := NamedField(text)) != "")
        return farm(f)
    if (Says(text, "Tokens") || RegExMatch(text, "i)honey\b"))
        return farm()
    return !(t.need >= 1000 && Near(text, " from ") <= 1)       ; "2.700.000 n from the Spider Field" can only be pollen
}
; Mondo Chick comes on the hour and leaves at a quarter past. For all other mobs this is 0.
MobDue(mob) {
    minute := Integer(FormatTime(A_NowUTC, "m"))
    return mob = "Mondo" && minute >= 12 ? A_TickCount + (60 - minute) * 60000 : 0
}
WhyNot(t) => t.kind = "" && t.HasProp("why") ? " (" t.why ")" : ""
