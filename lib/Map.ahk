; The Bee Swarm map: how to get to each field and how big it is.
; Routes come from Natro Macro (GPL-3.0; path authors: zaappiix, noobyguy, dully176, SuperDadof6).
;
; Steps:  "sa 67.5" walk back+left 67.5 tiles     "turn 4"  camera right 4 clicks (45 degrees each)
;         "down d" / "up d" hold or let go         "go 2"    keep walking 2 tiles with whatever is held
;         "jump 300" hold jump for 300 ms          "wait 200"
; Every route starts on the ramp by the red cannon, facing away from the hives.
; long = tiles from the middle to the far edge going forward, wide = to the side edge.
global LANE := ["sa 67.5", "turn 4", "w 31", "a 7.8", "s 10", "d 5", "w 1.5", "a 60"]
global CLIFF := ["down d", "jump 100", "go 2", "down w", "go 1.8", "up w", "go 30", "up d", "jump 300", "d 4", "w 5", "d 3"
    , "jump 300", "w 6", "wa 2", "w 8", "down w", "down d", "go 11", "up d", "jump 200", "wait 1100", "jump 200", "go 18"]
global PLACES := Map(
    "Sunflower", {bees: 0, long: 10, wide: 16.5, path: ["s 9", "sd 6.75", "turn 2", "d 29"]},
    "Dandelion", {bees: 0, long: 18, wide: 9, path: ["sa 39", "a 14", "turn -2"]},
    "Mushroom", {bees: 0, long: 11.5, wide: 16, blind: "aw", path: ["sa 36", "turn 4", "w 31.5"]},
    "Blue Flower", {bees: 0, long: 21.5, wide: 8.5, path: ["sa 86.875", "a 28", "turn -2"]},
    "Clover", {bees: 0, long: 14.5, wide: 13, path: ["sa 44.75", "a 52.5", "sd 2.8", "s 7.7", "a 20.5", "w 5.5"]},
    "Strawberry", {bees: 5, long: 11, wide: 13, path: ["sa 67.5", "turn 4", "w 31", "wa 7", "a 33.25", "wa 6.75", "turn -2"]},
    "Spider", {bees: 5, long: 12.5, wide: 14, shade: 3.6,    ; shade: rows at the far end that lie in the dark, so the edge shows up early
         path: ["sa 67.5", "turn 4", "w 31.5", "wa 13"]},
    "Bamboo", {bees: 5, long: 19.5, wide: 9, path: ["sa 67.5", "turn 4", "w 23.5", "wd 31.5", "d 10", "turn 2"]},
    "Pineapple", {bees: 10, long: 11.5, wide: 16.5, path: ["sa 67.5", "turn 4", "w 30", "wd 20", "turn 2", "w 43.5", "d 18", "w 6"
        , "turn -2", "w 65.5", "d 1.5"]},
    "Stump", {bees: 10, long: 13.5, wide: 13.5, round: true, path: ["sa 67.5", "turn 4", "w 30", "wd 20", "turn 2", "w 43.5", "d 18", "w 6"
        , "turn -2", "w 43", "wd 30", "d 24", "s 10", "turn 2"]},
    "Cactus", {bees: 15, long: 9, wide: 16.5, path: Join(LANE, ["w 49.5", "turn 4", "a 13.5"])},
    "Pumpkin", {bees: 15, long: 8.5, wide: 16.5, path: Join(LANE, ["d 3.75", "w 38", "wd 18", "w 10"])},
    "Pine Tree", {bees: 15, long: 15.5, wide: 11.5, path: Join(LANE, ["d 3.75", "w 38", "wa 33"])},
    "Rose", {bees: 15, long: 15.5, wide: 10, path: Join(LANE, ["d 3.75", "w 38", "turn -4", "d 14", "wa 15", "s 1", "wait 200"
        , "d 16", "w 49", "turn 2"])},
    "Mountain Top", {bees: 25, long: 14, wide: 12, path: Join(LANE, ["d 3.75", "w 85", "d 45", "s 50", "d 60", "wa 15.75"
        , "w 13.5", "turn 4"])},
    "Coconut", {bees: 35, long: 10.5, wide: 15, path: Join(CLIFF, ["up w", "a 13.5"])},
    "Pepper", {bees: 35, long: 10.5, wide: 13.5, path: Join(CLIFF, ["jump 200", "go 20", "down d", "go 9", "jump 300", "go 1"
        , "up w", "go 33", "jump 300", "go 4", "up d", "turn 2", "w 9", "d 1.5"])}
)
; Flights from the red cannon. "fire" presses E, "fire w" also starts holding w, "glide" opens the
; parachute or glider, "drop" closes it. Mountain Top needs no glider.
global FLIGHTS := Map(
    "Mountain Top", ["fire", "wait 2800", "w 6", "d 1"],
    "Bamboo", ["fire", "down a", "wait 1250", "glide", "wait 1000", "up a", "wait 1200", "drop", "turn -2", "wait 2000"],
    "Blue Flower", ["fire", "down a", "wait 675", "glide", "wait 2000", "up a", "wait 1250", "drop", "turn -2", "wait 1000"],
    "Cactus", ["turn 3", "fire w", "wait 967", "glide", "up w", "wait 2600", "drop", "wait 1500", "turn -3"],
    "Clover", ["turn -1", "fire w", "wait 1100", "glide", "up w", "wait 3767", "drop", "turn 1", "wait 1500"],
    "Pineapple", ["fire", "down a", "wait 1850", "glide", "wait 2750", "up a", "down s", "wait 1150", "up s", "drop", "turn 4", "wait 2000"],
    "Pine Tree", ["fire", "down ds", "wait 925", "glide", "wait 4500", "up s", "wait 500", "up d", "drop", "turn -4", "wait 2000"],
    "Pumpkin", ["fire", "down ds", "wait 950", "glide", "wait 2700", "up d", "wait 500", "up s", "wait 600", "drop", "turn -4", "wait 1500"],
    "Rose", ["turn 2", "fire w", "wait 580", "glide", "up w", "wait 3050", "drop", "wait 2000"],
    "Spider", ["fire s", "wait 1075", "glide", "up s", "wait 300", "drop", "turn 4", "wait 2000"],
    "Strawberry", ["fire", "down ds", "wait 700", "glide", "wait 1700", "up ds", "drop", "turn 2", "wait 2000"],
    "Stump", ["fire", "down a", "wait 1850", "glide", "wait 2750", "up a", "turn -2", "down wa", "wait 900", "up a", "wait 1650", "up w", "drop", "wait 1000"]
)
global FIELDS := ["Sunflower", "Dandelion", "Mushroom", "Blue Flower", "Clover", "Strawberry", "Spider", "Bamboo"
    , "Pineapple", "Stump", "Cactus", "Pumpkin", "Pine Tree", "Rose", "Mountain Top", "Coconut", "Pepper"]
Join(a, b) {
    out := a.Clone()
    out.Push(b*)
    return out
}
; Faster ways home. Only used in test runs until they've proven themselves in the real game (WayHome in FunnyBeeMacro.ahk).
; "cannonfly": fire the cannon you're standing at, open the glider and keep going straight for that many ms. Pine Tree is Natro's shortcut.
global FASTHOMES := Map(
    "Mountain Top", ["w 15", "down w", "jump 100", "go 1.5", "glide", "down wd", "wait 3600", "down w", "wait 3400", "drop", "up w", "s 1.5", "d 35", "s 2.7"],
    "Pine Tree", ["w 30", "a 25", "w 2", "s 30", "sd 23", "s 7", "d 5", "s 12", "jump 100", "s 9.5", "d 4", "turn 4", "cannonfly 3800", "s 3.3", "d 3", "w 1", "d 32", "w 9", "s 1.5", "d 35", "s 2.7"]
)
; Ways home, from the middle of each field to the ramp side of the hives. Resetting would be faster,
; but it empties your bag, so a bag with pollen always gets walked home. "portal" presses E and waits.
; "via Cactus x y": now standing in Cactus around x, y. It finds its exact spot there and goes on with that field's way home.
; "snow a,b,c": only when not on that red floor.
; "red a,b,c": only when standing on the red floor behind the fence: those steps go through the arch with the 5.
; "row": left of all the hives, so to the right along them until yours.
; "wall": in front of the hives, so straight to them. The others end against the ramp.
; Stump: "d 10" is the middle of the ramp up to the yellow cannon, 13 was its far edge.
; Pine Tree: all the way to the wall, then over Polar Bear's platform. 75 tiles stopped short of it at normal speed, and then it ended up by the red base.
global HOMES := Map(
    "Sunflower", ["turn -2", "d 13.5", "w 45", "s 2.25", "wa 25", "w 13.5", "s 1.5", "d 10", "s 2.7"],
    "Dandelion", ["turn 2", "w 13.5", "d 42", "w 28", "s 1.5", "d 35", "s 2.7"],
    "Mushroom", ["w 13.5", "a 27", "turn -4", "a 11.5", "w 72", "s 1.5", "d 35", "s 2.7"],
    "Blue Flower", ["d 18", "a 8", "w 85", "d 10", "s 4", "a 3", "turn 2", "portal", "d 5", "a 2", "sa 5", "a 22", "d 3", "s 8", "a 10", "d 10", "w 5", "s 4"],
    "Clover", ["w 18", "d 36", "s 4.5", "d 50.5", "w 36", "s 1.5", "d 35", "s 2.7"],
    "Strawberry", ["turn -2", "s 12", "sa 15", "a 18", "w 15", "a 6", "w 95", "s 1.5", "d 35", "s 2.7"],
    "Spider", ["w 22.5", "a 27", "turn -4", "w 64", "wd 5.5", "w 36", "s 1.5", "d 35", "s 2.7"],
    "Bamboo", ["a 15", "w 25", "d 7", "s 5", "d 15", "w 3", "d 17", "a 8", "d 8", "w 75", "d 10", "s 4", "a 3", "turn 2", "portal", "d 5", "a 2", "sa 5", "a 22", "d 3", "s 8", "a 10", "d 10", "w 5", "s 4"],
    "Pineapple", ["w 18", "d 31.5", "a 4", "s 10", "d 4", "turn -4", "w 60", "s 5.5", "d 10", "jump 50", "d 4", "cannon", "w 34", "s 1.5", "d 35", "s 2.7"],
    "Stump", ["d 40.5", "turn 2", "d 22.5", "s 22.5", "d 10", "w 40.5", "s 5.5", "d 10", "jump 50", "d 4", "cannon", "w 34", "s 1.5", "d 35", "s 2.7"],
    "Cactus", ["s 8", "sa 10", "s 14.5", "a 28", "w 36", "d 3", "w 4", "a 4", "w 27", "wa 2.75", "w 90", "s 1.5", "d 35", "s 2.7"],
    "Pumpkin", ["d 9", "turn -4", "s 9", "down s", "down a", "go 14", "jump 200", "go 14", "up s", "up a", "w 36", "wd 4.5", "wa 4.5", "w 27", "wa 3", "w 85.5", "s 1.5", "d 35", "s 2.7"],
    "Pine Tree", ["w 31", "d 95", "turn -4", "w 20", "wa 3", "w 18", "wd 6", "d 10", "a 2", "down w", "go 6", "jump 200", "go 145", "up w", "s 1.5", "floor", "red d 40,s 6,d 9,w 22", "snow s 4.5,d 40,w 11,d 70", "w 10", "d 70", "w 50", "a 7", "w 14", "a 8", "w 20", "s 1.5", "d 35", "s 2.7"],
    "Rose", ["w 12", "a 20", "d 8", "turn -2", "a 35", "w 41", "a 9", "w 28", "a 7", "w 14", "a 8", "w 20", "s 1.5", "d 35", "s 2.7"],
    "Mountain Top", ["s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "s 3", "a 1", "wd 36", "w 100", "d 32", "w 37", "s 1.5", "d 35", "s 2.7"],
    "Coconut", ["d 20.25", "down s", "go 22.5", "jump 50", "go 31.5", "up s", "a 33.75", "w 13.5", "s 1.5", "d 10", "s 2.7"],
    "Pepper", ["d 42", "turn -4", "w 45", "a 50", "w 49", "turn 2", "w 13.5", "s 1.5", "d 10", "s 2.7"]
)
