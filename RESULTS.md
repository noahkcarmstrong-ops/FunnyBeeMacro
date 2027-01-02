# Real trips home, newest way only

Only trips in the real game. A new way starts again at 0. "Lost" counts every time it didn't get home by itself on the way it was meant to.

| Zone | Way | Home | Lost | Seconds home | Who |
| --- | --- | --- | --- | --- | --- |
| Pine Tree | blue cannon, straight to the pad | 6 | 0 | 14 to 22 | Noah |
| Rose | off the ledge, through the gap in the fence | 4 | 1 | 9 to 15 | Noah (the miss: the Roblox menu swallowed the camera turn) |
| Cactus | jump and glide through the gate | 2 | 1 | 12 to 19 | Noah (the miss: the Roblox menu again. 1 more with the wrong speed, not counted) |
| Pumpkin | jump and glide through the gate | 3 | 0 | 17 to 24 | Noah (1 more miss with the wrong speed, not counted) |
| Pineapple | yellow cannon | 4 | 0 | 23 to 30 | Noah (1 more miss with the wrong speed, not counted) |
| Stump | yellow cannon, around the small pineapple egg | 2 | 0 | 18 to 33 | Noah (the way before this one: 0 home, 2 lost) |

## Pepper trips (Codex, Jan 1)
- 15:42:44 v0.47.102 BAD outbound, 56 s. Passed the coconut tree and finished below Pepper. No return attempted.

- 15:44:44 v0.47.102.1 BAD outbound, stopped in ticket shop before the earlier diagonal could be tested. No return attempted.

- 15:48:12 v0.47.104.1 BAD F2, Pepper flowers visible around a Red Clay Planter and Bloom. Grass 0.03. No departure.

- 15:48:48 v0.47.104.1 BAD F2 again after zooming out, grass 0.00. No departure.

- 15:51:06 v0.47.104.1 BAD F2, daylight and grass 0.00 despite visible flowers. No departure.

- 15:52:46 v0.47.104.2 F2 BAD at hive during conversion. Correct rejection, excluded from Pepper attempts.

- 15:54:32 v0.47.104.3 BAD outbound, facing-fields and ramp showed camera underneath avatar. Stopped at step 31. No return.

- 15:55:24 v0.47.104.3 BAD outbound after tilt correction. Caught right of snowy platform at step 14, reached 35 gate late and ended below map path.

- 15:56:42 v0.47.104.4 BAD outbound. Fell to lower step after wa 5, then wedged left of 35 gate. No return.

- 15:57:35 v0.47.104.5 BAD outbound. Short climb reached snowy platform, hit green frame left of 35 opening at step 20. No return.

- 15:58:31 v0.47.104.6 BAD outbound. Longer slide reached green gate frame before the upward jump. No return.

- 15:59:29 v0.47.104.7 BAD startup. Three missing prompts, still at 35 gate. Short slide untested.

- 16:00:47 v0.47.104.7 BAD outbound. Shorter diagonal still reached green frame by step 18. No return.

- 16:01:52 v0.47.104.8 BAD outbound. Backing off six tiles overshot the brown ledge and dropped onto red platform.

- 16:02:58 v0.47.104.9 BAD startup. Still on red platform after 3 tries. No departure.

- 16:03:59 v0.47.104.10 BAD startup. Three diagnostic shots show no menu after corner clicks. No departure.

- 16:04:57 v0.47.104.11 BAD outbound. Keyboard menu opened first try. Three tiles back hit seam and dropped below ledge.

- 16:05:57 v0.47.104.12 BAD outbound. 1.5 tile backstep still fell through seam. Keyboard menu worked.

- 16:06:24 v0.47.104.13 BAD startup. Pollen unreadable. Reset refused. No departure.
- 16:06:29 v0.47.104.13 BAD startup. Pollen unreadable again. Reset refused, auto-rejoin started. Stopped. Diagonal jump untested.

## Bugs (not about one zone)
- Codex: two unreadable pollen checks triggered auto-rejoin at 16:06:29 before any route started. Check window visibility before escalating to rejoin.
- Codex: two cases where three reset attempts left avatar in original location, then CheckClaim looked for hives (15:59 and 16:02). Investigating test menu input locally.
- Codex: F2 missed a visible Pepper field twice at night with a Red Clay Planter, Bloom and bees in the middle. f2-look-2 and 4 show flowers, 1 and 3 show sky. Investigating positioning only.
- Codex 15:44 Pepper departure: two missing hive prompts, then Hive wall by direction chose 3. facing-fields.jpg shows an angled view, ramp.jpg still at the hive, step 07 in the ticket shop. No purchase. Needs a ramp check before leaving.
- Movespeed: the game's page keeps the Haste number for a while after Haste is gone, so the base speed was read 30% too high. Fixed in lib/Speed.ahk.
- After a miss the macro kept the zone it guessed as the zone to farm. Fixed (FindZone, lib/Zone.ahk).
- Reset safety (Codex, code review only): with LostReset off, ResetToHive still accepts readings below 1%, including unknown (-1) on its second check. Needs confirmed zero before reset. No trip counted. **Fixed by Claude in 0.47.101**: an unreadable bar never counts as empty anymore.
- Joining again could end in a public server instead of the private one. Fixed in 0.47.100: it uses your link, or the same server. Without a link it resets when lost.

## Jan 1, 16:12 (0.47.108)
- Pineapple was taken for Pumpkin after a missed way home. Now it holds the screen against the map of the 8 likeliest zones, and a zone far from the way it walked can't win. Blind check without the game's messages: 6 of 6 zones right (`[Test] know=1` logs "Zone check").
- The Roblox menu sometimes opens by itself right when it starts for home, and swallows the camera turn. It now notices and checks its direction. Still unknown what opens it: the log says "Someone pressed Esc" or "Nobody pressed Esc".
- No hopping in Stump anymore.

## Jan 1, 16:27 (0.47.111), all 15 zones in one tour
- Stump 16:17: flew home fine, ran too far along the hives and stood between two of them, then wandered to the Ant Challenge. Now it runs until the button shows, and it never walks around without seeing the hives.
- Cactus 30 s, Pumpkin 24 s: the new search kept stepping back and forth at somebody else's hive. Fixed in 0.47.111, not tried in the game yet.
- Sunflower 16:22 BAD: tight against the wall the camera sees nothing. New way in 0.47.111, not tried yet.
- Dandelion 49 s: stopped short on the way to the ramp. 0.47.112 has ways without the ramp for the other 8 zones, not tried yet.
- Roblox menu 16:23:56: nobody pressed Esc. The log now lists everything the macro sent just before it opened.
- logs/mistakes.txt: one line and one picture for everything that goes wrong.

## Jan 1, 17:00 to 18:05, every miss and its fix
- 16:53 Stump, 17:43 Pumpkin, 17:52 Blue Flower: at the hives. Forgot the hive's number, ran past it with Haste, and a friend's red "Disabled Trade Requests" sign next to it. All fixed in the search (0.47.115 to .124).
- 17:04 Pumpkin, 17:45 Pineapple: never reached the cannon, wedged in the gap between two hives. Now a bit out from the wall until the ramp stops it (0.47.123).
- 17:04 Sunflower: the map check turned the camera around wrongly. It looks twice now (0.47.117).
- 17:20 Sunflower: the System page stayed open the whole trip. Now it looks for it and closes it (0.47.120).
- 17:12 Blue Flower: along Dandelion's fence. Now through the wide lane right of it (0.47.119).
- 17:34 Strawberry: behind the sign in front of the hives. Passes further right (0.47.121).
- 18:03 Clover: into the statue behind Dandelion's gate. Now through the wide lane too, and Dandelion one tile further left (0.47.125).
- 18:04 Pine Tree: "I don't know the way home", left over from being lost in the trip before. Erased after every reset and landing now (0.47.126).
- 18:05: after loading new files it couldn't get Roblox in front, gave up after 3 seconds and stood still. Keeps trying for 10 minutes now (0.47.127). The ways from Clover and Dandelion (0.47.125) and the fixes in .126 and .127 are NOT tried in the game yet.

## Jan 1, 18:16, fresh count (0.47.127)
- 11 of 11 so far, Clover, Dandelion and Pine Tree with their new fixes included.
- Blind zone checks today: 79 of 88 right, 2 sure but wrong (Blue Flower and Clover taken for Pumpkin). Flowers and map now have to agree (0.47.128).
- 18:27 Strawberry: hooked on Dandelion's fence. On the map you slide along it, in the game you don't. RULE: no way may touch that fence (x up to 26.5, z 63.7). Passes at x 32 now, and anything hooked goes around once (0.47.129).

## Open list, Jan 1, 18:40 (fix, then see it work in the real game, only then cross it off)
- [ ] 18:37 Pumpkin: another window came in front 8 times during the way home (somebody typing on the same PC). In the air the keys are gone and it falls short. It ended in Cactus. NOT fixed yet: notice it during a flight and make up for the lost distance.
- [ ] Strawberry next to the fence (0.47.129): not tried in the game yet.
- [ ] The Roblox menu opening by itself: last seen 16:23, cause unknown.
- [ ] Mushroom, Sunflower, Clover, Spider sometimes not recognised when lost (it knows it isn't sure, so it resets).
- Fresh count since 18:15: 20 of 22.

## Jan 1, 19:31: Mountain Top, full bag lost one hive away (fixed in 0.48.7)
Noah claimed his hive himself, so its number was unknown. Landed between hive 2 and 3, his was 2. The search for an unknown hive only went left
of where it landed. Now it looks at all six on both sides, closest first, and remembers where it found yours. Simulated: old code missed 89 of
450 cases, new code 0. Not tried in the real game yet.

## Jan 1, 20:08: stopped a quest at 21.6 of 30 million (fixed in 0.48.11)
Bamboo Boogie 2. A second look at the small quest list read "the Bamboo Field" as "BQoo", because the green of the bar ended right at that word.
It believed that over the quest menu and stopped. Now: that edge is taken out before reading (61 of 61 edge spots right, was 28), what the quest
menu said wins, Black Bear's and Brown Bear's quests know which zones they can ask for, and it reads the quest menu again before it ever stops.
All 99 real tasks from the day's log still come out the same. Not tried in the real game yet.

## Jan 1, 20:20: Star Journey 1 "done" with three tasks left (fixed in 0.48.13)
Pumpkin, Dandelion and the ants weren't finished. The big quest menu was open, and the reader of the small list saw only its first bar ("Complete!").
Also found: bars at 98.6% and up counted as full. Now: only the quest menu can say a quest is done, the small list never can; a full bar needs
"Complete!" or the full number; an open menu is closed first; "1" and "2" in a name are different quests; a task that was read right once keeps its meaning.
Also found by the new test: it could re-read the menu forever when only your own tasks were left. It stops and names them now.
New test: test/quests.py plays whole quests from Start to the end in a pretend game (garbled words, menu opening by itself, covered list).
46 of 46 right, plus Star Journey 1 from his exact numbers 2 of 2. Ants there go faster than in the game. Not tried in the real game yet.

## Jan 1, 20:28: Pine Tree, jumped over the cannon and ended in the red shop (fixed in 0.48.13)
It steered off right after pressing E, whether the cannon fired or not. Now it stands still, presses E, and only steers when the button is gone
for good; up to 5 tries. Didn't fire? Then it says so and starts the way home over. Pretend cannon: 1199 of 1200. Not tried in the real game yet.

## Jan 1, 21:48: Pine Tree, walked past the cannon and reset with 4 million in the bag (fixed in 0.48.14)
- Cause: brown bear form wasn't recognised, so it walked 36.0 while counting 31.2, 15% too far on every step. The old reader missed 42 of 149
  bear forms on real screenshots (535 looked at); BearFace gets 149 of 149, none false. Any zone can go wrong this way, not only Pine Tree.
- Pine Tree's way home starts with w 8 instead of w 10: with a 15% error 297 of 300 on the map, was 262. With the right speed 300 of 300.
- Missed the cannon anyway? Into Rose right behind it and home from there. Lost with a real bag: looks for flowers in every direction for
  30 seconds before it gives up. Neither was seen in the real game yet.

## Jan 1, 21:56: update came 2 minutes late (fixed in 0.48.15)
It looked once a minute, and every second look was at a page that can be 5 minutes old. Now every 15 seconds at the page that is never old, and the
other ways only after trouble. Three real updates against a pretend GitHub: 12.0, 12.4 and 8.6 s from push to running (the last with the first way broken).
- 0.48.16: on Noah's PC the page it asked first answered 404 at every start (17 of 17, reason unknown), so it was on slower ways all along. Five ways
  now, tested with the ones before broken: 12 to 16 seconds from push to running.

## Jan 1, 22:13: started the wrong way after a reset, three times in a row (fixed in 0.48.17)
Hive 1, next to the red cannon. The quick check didn't see its gold (reason not known), and the full look around then picked one step too far. That code
is from Jan 1, 14:57, not from tonight's updates. After a reset you always look at your own hive, so now that direction counts unless there's hardly any
wall there (Natro Macro checks it first too). On every logged look around: tonight's three right, was none. Not seen in the real game yet.

## Jan 1, 22:28 to 22:43: 0.48.17 in the real game
Pine Tree: 4 full bags, 4 home and sold, right direction after all 6 resets, 1 of 6 flights there missed, then flew again. First real proof for the bear and hive fixes.

## Jan 1, 22:45: quest not pinned (fixed in 0.48.18)
Three clicks on the quest button did nothing (most likely too short, down and up at once), and it went farming with the old pin. Real presses now, 6 tries,
and the whole pinning once more when it failed. Pretend game with 12% of clicks lost: 9 of 9 quests right, menu always open after 3 tries at most.

## Jan 1, 23:52: flew to Mountain Top once more with that task already done (fixed in 0.48.19)
The bar was full right when it left the hive, and it only checked the menu one trip later. Now it makes sure before leaving. Same 6 pretend quests:
old version 4 useless trips (72 trips), new one 0 (66 trips). Also fixed: a crash on a quest line that couldn't be read at all (23:42 and 23:53).
Real game: Mountain Top 20 million finished by itself, then went on to Dandelion. Pinning with 0.48.18 had no missed click anymore.

## Jan 2, 00:47: left the hive while the bees were still making honey (fixed in 0.48.20)
487,009 of 3.3 million (15%) came back into the bag. It says 0 as soon as the bees took the pollen, and what they haven't finished comes back when you
leave. Now it waits until your honey stands still for 3 seconds, and logs how long the bees needed after the 0. Pretend bags with 2.5 seconds: none left early
unless the bees pause for longer than that. Not seen in the real game yet.

## Jan 2, 00:50 to 00:57: selling with 0.48.20 in the real game
2 of 2 bags empty when it landed again (0.0%, was up to 10%). The bees needed 7.3 and 7.8 s after the bar said 0.

## Jan 2, 00:58: put the sprinklers down again on every trip (fixed in 0.48.21)
They stay until a reset, a death, leaving the game or putting them down in another field: every landing in two days of logs fits that. So it remembers them,
and does it again after 30 minutes to be safe. 3000 pretend landings with mobs and resets: never one missing, 1537 times nothing to do.
