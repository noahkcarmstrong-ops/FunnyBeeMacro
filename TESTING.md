# Testing together: two PCs, two AIs, one branch

Goal: every zone gets a way home that works in **at least 99 of 100 real trips**, with as few steps as possible and as fast as possible.
The branch is `ways`. Nothing from here goes to `main` until Noah says so.

## Who does what
| Who | Zones |
| --- | --- |
| Noah + Claude | Pine Tree, Rose, Cactus, Pumpkin, Pineapple, Stump |
| bigAbomb1234 + Codex | Pepper, Coconut (only he has the bees for those), Sunflower, Dandelion, Mushroom, Blue Flower, Clover, Strawberry, Spider, Bamboo, Mountain Top |

Only change the lines of your own zones. Found a bug that isn't about one zone (speed, rejoining, selling)? Write it under "Bugs" in RESULTS.md
first, so we don't both fix it.

## Set up
1. `git clone -b ways https://github.com/noahkcarmstrong-ops/FunnyBeeMacro.git FunnyBeeTest`, in a folder of its own.
2. Close every other copy of the macro. Open `FunnyBeeMacro.exe` in that folder (it runs the files next to it). Set the sprinkler, the number of
   bees and the glider, then close it. The Glider is needed for the cannon and jump ways.
3. Stand at your hive with an empty bag.
4. Add this to `settings.ini` (it's in the same folder):
```
[Test]
tour=Sunflower,Dandelion,Mushroom
sellat=6
ways=blue
do=start
```
   `tour` = the zones, one after the other, over and over. `sellat=6` = go home at 6%, so a trip takes a minute. `ways=blue` = use the new short
   ways in BLUEWAYS where there is one. `do=start` starts it, `do=stop` stops it, `do=empty` starts once the bag is empty,
   `do=join` first joins your own server (paste its link under You > My server). F3 also stops.
5. Changed a file while it runs? It picks that up by itself after the next time it sells. Raise VERSION (0.47.99.1, .2 ...) so the log shows it.

## Where things are
- `logs/<date>.txt`: everything it did. `Leaving from` = starts going home. `Converted` = sold. `Missed the way home` is followed by every step
  it took, with the speed it thought it had. `Tour <Zone>: good` or `BAD`.
- `logs/step-<Zone>-NN-<step>.jpg`: a picture after every step. Look at these before changing anything.
- The short ways: `BLUEWAYS` in lib/OldWays.ahk. The long ones from before: `HOMES` in lib/Map.ahk.
- The map: `WORLD` in lib/World.ahk has every zone's middle as [right, toward the hives, height], in tiles (4 studs). The hives stand at 87, number 1 at
  right = 46.6 and the next ones 9.15 further left. Every solid part around each zone is in lib/EnvMap.ahk.

## Steps you can use
| Step | Does |
| --- | --- |
| `turn 2` | turns the camera 2 x 45 degrees. Every way starts with one that makes it look at the hives |
| `w 12`, `wa 7` | walks that many tiles. w = toward the hives |
| `slide wa 20` | the same, but pushing along a wall on purpose. Ends stuck in a corner, always the same spot |
| `hopto w 4` | a jump up onto something |
| `fly w 2600`, then `steer wa 300` | jump, open the glider and hold that way, in milliseconds. 17.5 tiles a second forward, 6.7 down |
| `blue`, `yellow` | on a cannon's platform: finds the button, fires and glides to the hives |
| `hive 2` | the last step: up to the hives, onto the pad. The number is the hive it lands in front of |

## Rules
1. As few steps as possible. A jump, the glider or a cannon beats walking. Start every idea there.
2. End a long stretch against a wall or in a corner.
3. One change at a time, then test it for real. Count every trip in RESULTS.md, the misses too.
4. 10 of 10 in a row: go on with the next zone. 99 of 100: it's done. Any miss: find out why before running on.
5. Never spend tickets or items, never replace an amulet, never touch `main`.
6. Push small and often: `git pull --rebase origin ways`, then `git push origin ways`. Never force push.
