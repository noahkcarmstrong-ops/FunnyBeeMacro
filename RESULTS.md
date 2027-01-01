# Real trips home, newest way only

Only trips in the real game. A new way starts again at 0. "Lost" counts every time it didn't get home by itself on the way it was meant to.

| Zone | Way | Home | Lost | Seconds home | Who |
| --- | --- | --- | --- | --- | --- |
| Pine Tree | blue cannon, straight to the pad | 4 | 0 | 20 to 22 | Noah |
| Rose | off the ledge, through the gap in the fence | 2 | 0 | 14 to 15 | Noah |
| Cactus | jump and glide through the gate | 1 | 0 | 19 | Noah (1 more miss with the wrong speed, not counted) |
| Pumpkin | jump and glide through the gate | 1 | 0 | 24 | Noah (1 more miss with the wrong speed, not counted) |
| Pineapple | yellow cannon | 2 | 0 | 27 to 30 | Noah (1 more miss with the wrong speed, not counted) |
| Stump | yellow cannon, around the small pineapple egg | 0 | 0 | | Noah (the way before this one: 0 home, 2 lost) |

## Pepper trips (Codex, Jan 1)
- 15:42:44 v0.47.102 BAD outbound, 56 s. Passed the coconut tree and finished below Pepper. No return attempted.

- 15:44:44 v0.47.102.1 BAD outbound, stopped in ticket shop before the earlier diagonal could be tested. No return attempted.

- 15:48:12 v0.47.104.1 BAD F2, Pepper flowers visible around a Red Clay Planter and Bloom. Grass 0.03. No departure.

- 15:48:48 v0.47.104.1 BAD F2 again after zooming out, grass 0.00. No departure.

## Bugs (not about one zone)
- Codex: F2 missed a visible Pepper field twice at night with a Red Clay Planter, Bloom and bees in the middle. f2-look-2 and 4 show flowers, 1 and 3 show sky. Investigating positioning only.
- Codex 15:44 Pepper departure: two missing hive prompts, then Hive wall by direction chose 3. facing-fields.jpg shows an angled view, ramp.jpg still at the hive, step 07 in the ticket shop. No purchase. Needs a ramp check before leaving.
- Movespeed: the game's page keeps the Haste number for a while after Haste is gone, so the base speed was read 30% too high. Fixed in lib/Speed.ahk.
- After a miss the macro kept the zone it guessed as the zone to farm. Fixed (FindZone, lib/Zone.ahk).
- Reset safety (Codex, code review only): with LostReset off, ResetToHive still accepts readings below 1%, including unknown (-1) on its second check. Needs confirmed zero before reset. No trip counted. **Fixed by Claude in 0.47.101**: an unreadable bar never counts as empty anymore.
- Joining again could end in a public server instead of the private one. Fixed in 0.47.100: it uses your link, or the same server. Without a link it resets when lost.
