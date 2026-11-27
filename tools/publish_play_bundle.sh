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
rm -f /c/Projects/WaCa-*/dist/*.zip
cp "$S/README-play.txt" "$O/README.txt"
cp "$S/Install or Update WaCa Mods.bat" "$D/"
ls -d "$O"/?-* | sed 's|.*/||'
echo "published $O"
