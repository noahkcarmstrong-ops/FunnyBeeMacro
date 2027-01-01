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
    "Spider", {bees: 5, long: 13, wide: 14, shade: 3.6,    ; shade: rows at the far end that lie in the dark, so the edge shows up early
         path: ["sa 67.5", "turn 4", "w 31.5", "wa 13"]},
    "Bamboo", {bees: 5, long: 19.5, wide: 9, path: ["sa 67.5", "turn 4", "w 23.5", "wd 31.5", "d 10", "turn 2"]},
    "Pineapple", {bees: 10, long: 11.5, wide: 16.5, path: ["sa 67.5", "turn 4", "w 30", "wd 20", "turn 2", "w 43.5", "d 18", "w 6"
        , "turn -2", "w 65.5", "d 1.5"]},
    "Stump", {bees: 10, long: 12.5, wide: 13.5, round: true, path: ["sa 67.5", "turn 4", "w 30", "wd 20", "turn 2", "w 43.5", "d 18", "w 6"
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
; The same ways home with the Glider. "fly w 4180": jump, open it and hold w for 4.18 s. "steer wd 1640": keep flying, but that way. The next
; step on foot closes it.
global GLIDES := Map(
    "Blue Flower", ["turn 2", "d 14.6", "wd 42.2", "fly w 1128", "w 8.7", "s 1.5", "d 35", "s 2.7"],
    "Bamboo", ["turn 2", "d 15.6", "wd 26", "fly wd 1000", "steer w 300", "wa 6.9", "w 50.2", "d 2.9", "s 1.5", "d 35", "s 2.7"],
    "Mountain Top", ["turn 0", "wa 6.1", "w 17", "fly w 3850", "steer wd 2630", "s 1.5", "d 35", "s 2.7"]
)
; The ways home were worked out on a full size copy of the island: the shortest way around every wall, picked so that it still gets there
; when the walking is a bit off. Falling off an edge doesn't hurt. Every one ends at the wall of hives, where "s 1.5" goes up to it.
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
    "Sunflower", ["turn -2", "w 24.8", "wa 6.8", "s 1.5", "d 35", "s 2.7"],
    "Dandelion", ["turn 2", "s 2.9", "a 1.7", "s 1.5", "d 35", "s 2.7"],
    "Mushroom", ["turn -4", "w 6.1", "wd 6.5", "s 1.5", "d 35", "s 2.7"],
    "Blue Flower", ["turn 2", "d 17.5", "wd 75.3", "s 1.5", "d 35", "s 2.7"],
    "Clover", ["turn 0", "d 32.2", "w 6.6", "wd 38.1", "wa 6.2", "s 1.5", "d 35", "s 2.7"],
    "Strawberry", ["turn -2", "wa 9.2", "a 14.9", "w 62.4", "wd 8.6", "s 1.5", "d 35", "s 2.7"],
    "Spider", ["turn -4", "wd 25", "w 26.2", "s 1.5", "d 35", "s 2.7"],
    "Bamboo", ["turn 2", "d 15.5", "wd 26.1", "w 19.9", "wd 46.5", "s 1.5", "d 35", "s 2.7"],
    "Pineapple", ["turn -4", "w 17.3", "wd 63.4", "d 16.3", "wd 20.1", "w 59", "wd 10.8", "wa 9.4", "sa 1.9", "w 7.4", "s 1.5", "d 35", "s 2.7"],
    "Stump", ["turn 2", "d 39.2", "wd 71.4", "d 12.9", "wd 20.6", "a 4.8", "w 57.1", "sa 4.9", "s 3.8", "wd 30.1", "wa 2.6", "s 1.5", "d 35", "s 2.7"],
    "Cactus", ["turn 0", "d 11.5", "w 57.4", "wa 4.9", "w 41.3", "wa 18.7", "s 1.5", "d 35", "s 2.7"],
    "Pumpkin", ["turn -4", "wd 17.1", "w 69.6", "s 9.4", "wa 7.6", "w 42.9", "d 3.2", "wa 19.2", "s 1.5", "d 35", "s 2.7"],
    "Pine Tree", ["turn -4", "w 5.3", "wa 33", "w 44", "wa 8.6", "w 40.1", "wd 5.3", "wa 19.5", "s 1.5", "d 35", "s 2.7"],
    "Rose", ["turn -2", "ramp s 90", "s 10.5", "a 24", "w 50.3", "wa 11.7", "w 42.6", "d 6.4", "wa 23.7", "s 1.5", "d 35", "s 2.7"],
    "Mountain Top", ["turn 0", "a 2.5", "w 24.8", "wd 29.8", "w 26.8", "wd 48.4", "s 1.5", "d 35", "s 2.7"],
    "Coconut", ["turn 0", "wd 1.6", "s 27.5", "a 11.2", "sa 12.7", "s 1.5", "d 35", "s 2.7"],
    "Pepper", ["turn -2", "d 0.5", "s 15.7", "sa 78.9", "a 29.3", "s 1.5", "d 35", "s 2.7"]
)
