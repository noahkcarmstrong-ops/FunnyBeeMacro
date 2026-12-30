# Funny Bee standalone preview

This separate Windows x64 app uses the Windows .NET Framework and runs without AutoHotkey. Build with Windows PowerShell from the repository root using `& .\standalone\build.ps1`. The build embeds the field dimensions from lib/Map.ahk and trained model from lib/tokens.txt. Keep the GPL-3.0 license and Natro Macro credits with the source.

## Use

1. Close the old macro using its × button. Open bin/FunnyBeePreview.exe.
2. Choose the field and your unboosted speed. Leave movement unchecked for a visual check.
3. Stand near the middle of that field in Roblox. Zoom out fully. Aim the camera down about 50 degrees with the field edges lined up. Press F2 and check the green outline. Press F3 to stop.
4. Only if the outline fits, enable movement in the app, focus Roblox, point at flowers near the middle of the screen and press F2 again. Keep menus and chat closed. F3 stops. Losing focus also stops input.
5. Movement mode stops at 95% for a manual walk home. The app never resets, sells, or uses items.

## Scope

This is a supervised field preview. It reads pixels, finds field edges, tracks tokens, estimates movement speed, reads pollen, and can collect with a compact figure eight. The overlay and detector share the same frame rate. The field name and camera alignment are manual. Live gameplay is unverified. The full route system, hive and quest automation, hazard handling, sprinklers, alternate patterns and updater still belong to the original beta. The preview does not replace the installed shortcut or share settings.

## Offline checks

Run the executable with `--smoke` to open and close the UI without hotkeys, or `--replay <folder>` to analyze full-size JPG screenshots without controlling the game. The replay writes bin/replay.txt with filename, detection count, bag estimate, speed estimate and field visibility. It assumes Rose and speed 28 for the regression run. It checks lost.jpg eight times from the initial center estimate. Static screenshots cannot measure live tracking accuracy.
