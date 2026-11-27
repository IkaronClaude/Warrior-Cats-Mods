#!/bin/sh
# The operator's PLAY build: every WaCa mod (newest package of each repo, the play switches of assemble_test_bundle.sh),
# UE4SS for a game without it, as a NEW folder Z:/WaCa/WaCa-mods-play-<time> (nothing old is touched), plus the
# one-click launcher "Z:/WaCa/Install or Update WaCa Mods.bat" that always runs the newest such folder.
# Usage: publish_play_bundle.sh [<dir>]      (default Z:/WaCa)
set -e
D="${1:-/z/WaCa}"; T=/c/Projects/WarriorCats-Mod/tools; S=/c/Projects/WarriorCats-Mod/install-split
O="$D/WaCa-mods-play-$(date +%Y%m%d-%H%M%S)"
[ -e "$O" ] && { echo "$O exists"; exit 1; }
sh $T/assemble_test_bundle.sh "$O" | tail -1
# PLAY, not test: WaCa Hunting at its release defaults - the test switches (hunting by chance: ~20% for an apprentice;
# fleeing prey that vanish) left a new cat no prey to catch on its first day's hunt (operator 2026-11-27)
cp /c/Projects/WaCa-Hunting/Mods/WaCaHunting/config/hunting.ini "$O"/5-WaCa-Hunting-*/files/Wrc/Binaries/Win64/ue4ss/Mods/WaCaHunting/config/hunting.ini
rm -f /c/Projects/WaCa-*/dist/*.zip
cp "$S/README-play.txt" "$O/README.txt"
cp "$S/Install or Update WaCa Mods.bat" "$D/"
ls -d "$O"/?-* | sed 's|.*/||'
echo "published $O"
