# To do, in this order
1. **0.36 is this branch's code** (main is 0.35). Changed: lib/tokens.txt (retrained token brain) and lib/Danger.ahk (a small mob has to be seen in two looks in a row). The Danger change passed the simulator. The new tokens.txt never got its test run. Load it, farm once, publish.
2. **home/**: safer walk home. Half done, written against 0.33, so merge by hand. Real failure: with a full bag in Sunflower it got stuck behind a building near the hives while the player clicked on his second monitor. Goals: check the Sunflower way home, notice lost key presses when Roblox isn't in front, and try again instead of stopping. Never reset with pollen.
3. **claim/**: walk to a free hive and claim it after joining, remember the slot. Half done, written against 0.33. Never do this when the player already has a hive.
4. Try the "New stuff" switch in the real game: ants, claiming quests, dispensers. Fix what fails, then take each one out from behind Extras().
