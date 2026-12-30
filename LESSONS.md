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

## Code
- **The menu's animation holds up everything slower than 17 ms.** After an update the checker and F1 to F8 never got switched on. Rule: startup, popups and updating run in Critical.
- **Never fail silently.** The updater hid its errors, so nobody could see why it stood still. Log the reason, once.
- **GitHub's raw files can be 5 minutes old.** Ask git for the newest commit and download from exactly that commit.
- **A_Index in a while loop is the while's own**, not the outer loop's.
- **Loading code (validate) freezes the keys.** Never while walking.

## Working
- **Find out which copy is running** before reading a log. There can be more than one on a PC.
- **A test that passes once can hide a saved setting.** Also run it with the setting wrong.
