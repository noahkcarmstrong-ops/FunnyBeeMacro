# Funny Bee Macro: read this first

**Read LESSONS.md first, and add to it with every bug you fix.**
A public Bee Swarm Simulator (Roblox) farming macro in AutoHotkey v2. Two owners work on it in turns with their own AI helper (Claude or ChatGPT Codex), never both on `main` at the same time. Testing side by side goes on the branch `ways`: read TESTING.md. **Everything on `main` goes to every player's PC by itself within a minute or two**, so only push what works.

## Every session
1. Clock in: `git pull --rebase origin main`. Read the last lines of WORKLOG.md.
2. Work around what's here. Fix and extend the core parts, don't rewrite or replace them.
3. Test before publishing. The main file has to load without a warning or error (AutoHotkey 2.0.36, `/validate`).
4. Raise `VERSION` at the top of FunnyBeeMacro.ahk, then `bash publish.sh "short note"`. That is the only way to release: it makes latest.txt with the file hashes. Don't write latest.txt by hand.
5. Clock out: add a few lines to WORKLOG.md (what changed, what's untested, what's next). Push unfinished work to the `next` branch, never to `main`.

## Is it picture perfect? (ask before every release, for every new feature)
1. Can this mess anything up: stop farming, lose pollen, get stuck, cover the screen? If yes, make it safe or leave it out. It's not worth it.
2. What if what it sees is wrong, late or missing? One bad look may never turn, stop or reset anything.
3. Did I try it with the setting wrong, the camera turned, something solid in the way, and an update in the middle?
4. `python3 test/zones.py`: a pretend field for all 17 zones with exactly that trouble (about 20 minutes). publish.sh refuses if not every zone passes. Never edit test/passed.txt by hand and never loosen the test to get a pass. A new kind of bug gets added to the test first.

## Hard rules
- Resetting the character EMPTIES the pollen bag. Never reset with pollen in it. One exception (Noah): lost, no flowers in sight and under 25% in the bag, see SafeHome().
- Never spend tickets, royal jelly or items, and never replace an amulet, unless a setting that is off by default says so.
- Never guess game facts. Check a wiki or Natro Macro's code.
- It must work on every screen size: read the screen with Grab() and click with PointAt() (virtual 100% size, see lib/See.ahk).
- Say honestly what was tested and what wasn't.
- License is GPL-3.0 with credits to Natro Macro. Keep both.
- Before building something hard, look how other open source macros do it, and rework that if it is a good base (Noah wants this). Only with a license that fits GPL-3.0, and always with credit in LICENSE.md and the file. No license in the repo means no.
- Popups and menus: short plain words, game style, no clutter.
- Every copy asks GitHub once a minute (lib/Update.ahk). Stopped: it updates right away. Running: at the next calm moment, also in the middle of a field. It writes down where it stands (InstallUpdate), the new version reads that and goes on right there (Resume, GoOnHere). Change NEWS together with VERSION, people see it in a popup.
- Update files may only be FunnyBeeMacro.ahk, LICENSE.md and `lib/<name>.ahk|ini|txt`. The updater refuses anything else.

## Core parts
- FunnyBeeMacro.ahk: main loop (StartMacro, FarmTrip, Farm, GetTokens, GoHome, Convert), sprinklers, HUD.
- lib/Tokens.ahk + tokens.txt: token eyes (compiled C, source in the comment at the bottom, plus trained decision trees), token choice, field edges, position.
- lib/Danger.ahk: mobs, health, hopping, farming around bosses. lib/Zone.ahk: camera direction, start in a zone.
- lib/Map.ahk: routes, flights, ways home, field sizes. lib/Walk.ahk + Speed.ahk: live movespeed math.
- lib/Quest.ahk: reads quests, picks the best field (YIELD table). lib/Honey.ahk: honey reader and goal.
- lib/Menu.ahk, Popup.ahk: the UI. lib/Mouse.ahk: second monitor support. lib/See.ahk: screen capture and UI scale. lib/Update.ahk: auto-update.
- lib/Solid.ahk: solid objects in a field. It notices when the picture stands still while keys are down, remembers the spot and walks around it.
- test/: the pretend game and the zone test. Linux with wine, xvfb and openbox. It should run on Windows with AutoHotkey too, but nobody tried that yet.
- lib/Know.ahk: which zone am I in (F2). lib/Chams.ahk: the ESP. lib/Tour.ahk: test mode for the real game, only on with [Test] in settings.ini.
- lib/Rejoin.ahk: reconnecting and getting out of trouble. lib/Claim.ahk: claiming a hive.
- lib/Sight.ahk + lib/Eyes.ahk: the token AI. Eyes runs as its own process (ONNX Runtime, graphics card or processor) and gets pictures through shared memory. Its files are on the branch `eyes`, pinned by commit and SHA-256 in Sight.ahk, downloaded once into `eyes\`. lib/Tokens.ahk has the old detector as a backup, and the tracking.
- FunnyBeeMacro.exe: one file with the engine, exe/Boot.ahk and the whole macro packed inside. It unpacks to %LOCALAPPDATA%\FunnyBeeMacro (or next to a FunnyBeeMacro.ahk that is already there) and starts it. It updates itself after opening, so it only needs a rebuild when exe/ changes or once in a while: `node exe/build.mjs path/to/AutoHotkey64.exe`.
- To start the macro from code use ENGINE and Restart() (lib/Update.ahk), never A_AhkPath or Reload().
- AutoHotkey names ignore upper/lower case: a local `fields` hides the global FIELDS.
- Players' logs and pictures are in the `logs` folder next to the macro. Look there first when something goes wrong.

(CLAUDE.md and AGENTS.md are the same file for two different helpers. Change both together.)

## Ways home and to the zones (Noah, 2027-01-01)
- **As few steps as possible.** Every step is another spot to mess up. A jump, the glider or a cannon beats a long walk.
- End a stretch against a wall or a corner. That takes out every mistake made before it.
- Only real trips in the real game decide if a way is good: 99 of 100 is the minimum, 100 is the goal. The pretend game proves nothing about that.
- Never swap a way that works for one that is only calculated.
- Lost and no flowers in sight: no walking around. Small bag: reset. Fuller bag: join again, that keeps it.

## Every mistake gets a fix
Noah's rule: no miss goes under the radar. Read logs/mistakes.txt after every round, also the small ones. Find the cause, fix it, write it in RESULTS.md, and only cross it off after seeing it work in the real game. Never call something fixed that wasn't tried there.
