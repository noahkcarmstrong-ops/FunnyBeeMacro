# Lessons: mistakes this macro already made

Read this before changing anything, and add to it with every fix: what went wrong, why, and the rule. Don't repeat one.

## Seeing
- **Night isn't "gone".** At night the red flowers are half as bright, so the macro thought it fell off Mountain Top and walked home with 77K. Rule: compare how red something is with the other colors (r > 2.2 g), never a fixed brightness. Try every color check on a day and a night picture.
- **Solid green isn't a field.** The 25 bee gate got read as grass and it walked off the edge. Rule: a field has flowers in it.
- **One bad look proves nothing.** Before leaving, stopping or resetting, ask a second, different source: the game's own "+Honey (from … Field)" text, the pollen bar, the edges.
- **The camera keys can be the other way around** (Page Up and Page Down), and a saved setting can be wrong. Rule: after every tilt check that the field is really in view, and flip if not.
- **Bees, flower middles and "+123" numbers look like tokens to a simple detector**, and our own sprinkler does to the AI. What never goes away isn't a token: remember the spot and leave it alone.
- **A picture is always a bit old** (45 to 90 ms). Placing what it shows at where you are *now* puts it half a tile off. Use PosAt(moment - ScreenLag).
- **Test detection on real pictures from logs, with the found boxes drawn on them.** Numbers alone hid that three out of four "tokens" were wrong.
- **Nothing on screen may stop farming by itself.** A Ticket Planter's button did. Planters, sprouts, bosses, bubbles and night will all fool something. Every way out of the farming loop goes through StillFarming(), where one sign that we're still here is enough to stay. Never add an exit that skips it.
- **Never fill a gap in what we know with the menu.** F2 couldn't read the zone's name, took the field from the menu, and farmed Rose with the size of Mountain Top. Unknown stays unknown (shown with a "?") until something we see says it.
- **Check the size table against measured pictures.** Spider was in it with width and length swapped, so its two ends kept disagreeing and the position jumped 8 flowers. Its last rows are in the shade of the cave, where edges can't be seen.

## Moving
- **Stopped moving isn't "at the ramp".** It got stuck 2 tiles from the hive and jumped for the cannon too early. Rule: a step that misses gets tried again from where you are, before any reset.
- **Resetting empties the bag.** Never with pollen in it.
- **Something went wrong isn't "go home".** First check: still in the right field with room in the bag? Keep farming. Go sell at 95%.
- **Don't throw away a correction because it's big.** Edges showed for 40 seconds that we stood 12 flowers off, and a "more than 3 can't be right" rule ignored it. Rule: small errors fix fast, big ones after five looks in a row that agree.
- **Tokens lie still.** If they all seem to move, it was us.
- **At night nobody can press Start.** A stop costs hours, a retry costs a minute. Rule: every new `throw StopRun` has to make sense to Rescue() in lib/Rejoin.ahk.

- **Pushing against something solid looks like walking.** Under the giant flower in Blue Flower it believed it ran 28 flowers. Rule: if the picture stands still while keys are down, none of those steps were real. Compare with a picture from a third of a second ago, never the last one: on a slow PC two in a row are the same (that saw 18 walls that weren't there).
- **The camera can get turned at any moment**, and nobody noticed for a whole run. Rule: check it every 2.5 seconds and before believing any big jump.
- **A flower grid looks straight from 8 sides.** Diagonals fool the angle check, quarter turns look identical. What tells them apart: a straight field edge (diagonal), length against width (quarter), the known view from the middle (half).
- **Behind something big there's no grass to see on any side.** It took that for cliffs all around and stood still for 20 seconds. Rule: no grass far from the end of the field means the view is blocked, so walk past it sideways.
- **A weak hint may not hold up strong proof.** One shared waiting time did that. Give each its own.
- **After a quarter turn the two ends of a field disagree**, and the position jumps back and forth by twice the difference between length and width.
- **The camera is never farther than all the way out.** Something covering a field edge taught it a wrong zoom, and it stood 2 to 3 flowers off for 20 seconds.

- **"Walk 75 tiles" ends somewhere else every time.** Boosts, bumps and landings change it, and Pine Tree's way home stopped 10 tiles short for weeks. Rule: walk until something solid stops you, so a little too far, and count only the short steps after it.
- **A way home without pictures of every step is a guess.** One evening with a picture per step fixed more than all the reading before it.
- **Decorations move in.** Beesmas put a present into the only opening. Rule: at the end look for the hives, don't count on the last steps.
- **Standing next to the hive isn't on it.** It jumped past the pad and pressed E behind it. Stop, land, step back, then press.
- **We know which way we look, so don't measure it again.** Looking for the wall a second time was one notch off at the first and last hive, and it ran past the cannon into the ticket shop.
- **Outrunning mobs doesn't work, hopping does.** The search for the best escape took so long that the mob was there first.
- **In the air everything on the ground looks farther away.** Position fixes were up to 15 flowers wrong while hopping, until the height was in the math.
- **A shadow can take all the green out of grass.** Then the field seems to end there. Dark gray behind an edge can't move us far.

## Code
- **Timers cut in anywhere.** Two of them used the same list and it crashed. Rule: code that shares a list with a timer runs in Critical.
- **The menu's animation holds up everything slower than 17 ms.** After an update the checker and F1 to F8 never got switched on. Rule: startup, popups and updating run in Critical.
- **Never fail silently.** The updater hid its errors, so nobody could see why it stood still. Log the reason, once.
- **GitHub's raw files can be 5 minutes old.** Ask git for the newest commit and download from exactly that commit.
- **A_Index in a while loop is the while's own**, not the outer loop's.
- **Loading code (validate) freezes the keys.** Never while walking.

- **A global in the main file below the first `return` never gets its value.** Put it into a lib file. And lib files load before INI exists: use A_ScriptDir there.
- **Red isn't a button.** The red base looked like "Stop Making Honey" and it stood there selling for an hour. Read the words.
- **Reading words takes most of a second.** Doing it at every step at the same wrong sign cost 20 minutes. Remember a "no" for 2 seconds.
- **Every loop needs something that ends it.** WatchConnection throws when nothing new happened for 150 seconds outside a field.

## Working
- **Find out which copy is running** before reading a log. There can be more than one on a PC.
- **A test that passes once can hide a saved setting.** Also run it with the setting wrong.

- Flowers look the same from all four sides. Never turn the camera only because the flowers say so: what stands around the zone has to agree (Env.ahk).
- After a push the spot is wrong for a moment and the flowers fix it. Anything else that corrects the spot has to wait until the flowers are locked on, or it gets corrected twice.
- A picture in memory can be upside down (CreateDIBSection starts at the bottom). Look at a saved picture before believing a failing test.
- Everything that waits before the run has really started uses Nap(), not Sleep(), or Stop can't get through (QuestMenu.ahk).
- Measure on a real picture before writing a reader. The quest menu reader looked for the name where the bear's face is, and called an open menu closed.
- Two global names that are the same break each other without an error: SPOTS was both the places and the walking patterns.
