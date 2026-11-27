WaCa mods - play build

To install OR update: double-click "Install or Update WaCa Mods.bat" (one folder up, next to the builds). It runs
the newest build's install-all.bat. Run it again whenever a new build appears - that's the update.

What it does:
- finds the game through Steam (or asks once for its folder, and remembers it);
- waits if the game is running (close it first);
- installs UE4SS (the mod loader) if the game doesn't have it - an existing UE4SS is left as it is;
- moves the old all-in-one WaCa ModKit aside if it's still there (nothing is deleted);
- installs / updates all seven mods, Core first: WaCa Core, Keybinds & Mouse, Looks, Clan Life, Hunting, Graphics,
  Cutscenes - and the story pack WaCa First Day (a new apprentice's first day: your mentor shows you the territory
  before the deputy's tasks begin; new cats only). It prints each mod's old -> new version.

Your settings are kept: a setting you changed stays changed after an update, every other setting takes the update's
default. (The first update by this installer can't tell what you changed yet - it saves your old config folder as
Mods\<Mod>\config-backup-<time> and says so.) A mod you switched off (removed its enabled.txt) stays off.

Switched on in this build (the release default is off): the clan sim (WaCaClanLife\config\clanlife.ini). WaCa
Hunting's own defaults are on: hunting by chance, fleeing prey, the wind, fishing (hunting.ini). An apprentice's hunt
duty counts hunting attempts (every pounce at prey); from warrior on, prey caught.

Not touched: test-only mods from earlier test bundles (WaCaQA, WaCaStoryPackExample) - delete those folders from
ue4ss\Mods if you don't want them.

If something breaks: send ue4ss\UE4SS.log and Mods\WaCaCore\WaCaNative.log (and the newest folder in
%LOCALAPPDATA%\Wrc\Saved\Crashes if the game crashed).
