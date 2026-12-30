# Work log (newest last)
## 2026-12-30, Noah
- 0.33 is out: new token eyes, green gate counts as an edge, farms around Mondo Chick, live speed math, quest menu, best field per color, all quests at once. Tested on screenshots and in a simulator, not yet in the real game.
- Known problem: the walk home from Sunflower got stuck once with a full bag.
- 0.34: 14 bug fixes from a review. The big ones: an update found during a run froze the walking keys for a second, dodging could run off an edge, "All of them" could never end, quest stops happened with a full bag. Tested in the simulator and small tests, not in the real game.
- 0.35: new quest helpers behind the menu switch "New stuff" (S["Extras"], off by default): ants with the free ant pass (lib/Ants.ahk), claiming finished quests and taking the next (lib/Givers.ahk), free dispensers, boosters and the Wealth Clock when a quest asks (lib/Places.ahk). Nobody tried these in the real game yet. When one works, take it out from behind Extras(). Quest text reading knows about 45 kinds of tasks now, that part is always on.
- 0.36, both: FunnyBeeMacro.exe, no AutoHotkey install needed any more. Fresh install, updates and a broken update were tested in Wine, not on real Windows.
  From bigAbomb1234 (from his folder, he never pushed): recovery when the field is lost, tighter field edges, faster scans, better token tracking, steadier bear speed, boxes around tokens (Chams, F6), a full bag means 95%, no reset unless the bag reads empty. Changed when merging: leaving a field early no longer stops the run, it walks home and sells.
- His C# rewrite is saved on `next` in drafts/standalone. It's an early preview without sprinklers, second monitor support or updates.
- Next: a safer walk home and claiming a hive after joining (drafts on `next`), then trying the New stuff switch.
- 0.37: removed the bee that flew across the menu. The one in the corner stays.
- 0.38: the camera went into the floor after F2 on PCs where Page Up and Page Down tilt the other way (found by bigAbomb1234, his copy only had it as a setting: [Camera] down=lookup). Now F2 and the hive start try the other direction by themselves and remember the one that works. Reproduced and tested in the simulator.
- 0.39: updates reworked (asks git every minute, popup, installs when stopped or right after selling, logs why if it fails). Found why copies went deaf after updating: the menu's animation starved the startup. Fixed: "fell off the mountain" at night, walking home with an almost empty bag, jumping for the cannon too early, looking at the sky after landing with the camera keys the wrong way around. LESSONS.md is new.
- Next (Noah's wish): better token detection and Chams, without the edge box.
