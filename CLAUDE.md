# Funny Bee Macro: read this first

**Read LESSONS.md first, and add to it with every bug you fix.**
A public Bee Swarm Simulator (Roblox) farming macro in AutoHotkey v2. Two owners work on it in turns with their own AI helper (Claude or ChatGPT Codex), never at the same time. **Everything on `main` goes to every player's PC by itself within a minute or two**, so only push what works.

## Every session
1. Clock in: `git pull --rebase origin main`. Read the last lines of WORKLOG.md.
2. Work around what's here. Fix and extend the core parts, don't rewrite or replace them.
3. Test before publishing. The main file has to load without a warning or error (AutoHotkey 2.0.36, `/validate`).
4. Raise `VERSION` at the top of FunnyBeeMacro.ahk, then `bash publish.sh "short note"`. That is the only way to release: it makes latest.txt with the file hashes. Don't write latest.txt by hand.
5. Clock out: add a few lines to WORKLOG.md (what changed, what's untested, what's next). Push unfinished work to the `next` branch, never to `main`.

## Hard rules
- Resetting the character EMPTIES the pollen bag. Never reset with pollen in it.
- Never spend tickets, royal jelly or items, and never replace an amulet, unless a setting that is off by default says so.
- Never guess game facts. Check a wiki or Natro Macro's code.
- It must work on every screen size: read the screen with Grab() and click with PointAt() (virtual 100% size, see lib/See.ahk).
- Say honestly what was tested and what wasn't.
- License is GPL-3.0 with credits to Natro Macro. Keep both.
- Popups and menus: short plain words, game style, no clutter.
- Every copy asks GitHub once a minute (lib/Update.ahk). Stopped: it updates right away. Running: after the next sell, then it goes on. Runs started with F2 wait until you stop. Change NEWS together with VERSION, people see it in a popup.
- Update files may only be FunnyBeeMacro.ahk, LICENSE.md and `lib/<name>.ahk|ini|txt`. The updater refuses anything else.

## Core parts
- FunnyBeeMacro.ahk: main loop (StartMacro, FarmTrip, Farm, GetTokens, GoHome, Convert), sprinklers, HUD.
- lib/Tokens.ahk + tokens.txt: token eyes (compiled C, source in the comment at the bottom, plus trained decision trees), token choice, field edges, position.
- lib/Danger.ahk: mobs, health, dodging, farming around bosses. lib/Zone.ahk: camera direction, start in a zone.
- lib/Map.ahk: routes, flights, ways home, field sizes. lib/Walk.ahk + Speed.ahk: live movespeed math.
- lib/Quest.ahk: reads quests, picks the best field (YIELD table). lib/Honey.ahk: honey reader and goal.
- lib/Menu.ahk, Popup.ahk: the UI. lib/Mouse.ahk: second monitor support. lib/See.ahk: screen capture and UI scale. lib/Update.ahk: auto-update.
- lib/Know.ahk: which zone am I in (F2).
- lib/Rejoin.ahk: reconnecting and getting out of trouble. lib/Claim.ahk: claiming a hive.
- lib/Sight.ahk + lib/Eyes.ahk: the token AI. Eyes runs as its own process (ONNX Runtime, graphics card or processor) and gets pictures through shared memory. Its files are on the branch `eyes`, pinned by commit and SHA-256 in Sight.ahk, downloaded once into `eyes\`. lib/Tokens.ahk has the old detector as a backup, and the tracking.
- FunnyBeeMacro.exe: one file with the engine, exe/Boot.ahk and the whole macro packed inside. It unpacks to %LOCALAPPDATA%\FunnyBeeMacro (or next to a FunnyBeeMacro.ahk that is already there) and starts it. It updates itself after opening, so it only needs a rebuild when exe/ changes or once in a while: `node exe/build.mjs path/to/AutoHotkey64.exe`.
- To start the macro from code use ENGINE and Restart() (lib/Update.ahk), never A_AhkPath or Reload().
- AutoHotkey names ignore upper/lower case: a local `fields` hides the global FIELDS.
- Players' logs and pictures are in the `logs` folder next to the macro. Look there first when something goes wrong.

(CLAUDE.md and AGENTS.md are the same file for two different helpers. Change both together.)
