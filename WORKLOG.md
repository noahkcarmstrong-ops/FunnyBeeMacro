# Work log (newest last)
## 2026-12-30, Noah
- 0.33 is out: new token eyes, green gate counts as an edge, farms around Mondo Chick, live speed math, quest menu, best field per color, all quests at once. Tested on screenshots and in a simulator, not yet in the real game.
- Known problem: the walk home from Sunflower got stuck once with a full bag.
- 0.34: 14 bug fixes from a review. The big ones: an update found during a run froze the walking keys for a second, dodging could run off an edge, "All of them" could never end, quest stops happened with a full bag. Tested in the simulator and small tests, not in the real game.
- 0.35: new quest helpers behind the menu switch "New stuff" (S["Extras"], off by default): ants with the free ant pass (lib/Ants.ahk), claiming finished quests and taking the next (lib/Givers.ahk), free dispensers, boosters and the Wealth Clock when a quest asks (lib/Places.ahk). Nobody tried these in the real game yet. When one works, take it out from behind Extras(). Quest text reading knows about 45 kinds of tasks now, that part is always on.
- Next: a safer walk home and claiming a hive after joining (drafts are on the `next` branch).
