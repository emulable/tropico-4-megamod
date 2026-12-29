#!/bin/sh
# Tropico 4 Megamod: install or remove on the Steam Deck, Linux and the Mac.
#
#   sh install-deck-linux-mac.sh                    install
#   sh install-deck-linux-mac.sh remove             take the mod out again
#
# If it does not find the game, give it the game's folder as well:
#
#   sh install-deck-linux-mac.sh "/path/to/Tropico 4"
#   sh install-deck-linux-mac.sh remove "/path/to/Tropico 4"
#
# It copies the files of the "Manual install" folder beside it, and "remove" deletes those same files and nothing
# else. The game's own files are not changed. This is a plain text file: read it first if you like.

set -eu

FILES="$(cd "$(dirname "$0")" && pwd)/Manual install (copy contents into game folder)"
[ -d "$FILES" ] || { echo "The folder \"Manual install\" is not beside this script. Unpack the whole download."; exit 1; }

WHAT=install
if [ "${1:-}" = remove ]; then WHAT=remove; shift; fi

is_game() { [ -d "$1" ] && ls -A "$1" | grep -qix 'tropico4\.exe'; }

GAME="${1:-}"
if [ -z "$GAME" ]; then
    found=0
    for d in \
        "$HOME/.local/share/Steam/steamapps/common/Tropico 4" \
        "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common/Tropico 4" \
        /run/media/*/steamapps/common/"Tropico 4" \
        /run/media/*/*/steamapps/common/"Tropico 4" \
        "$HOME/Library/Application Support/CrossOver/Bottles"/*/drive_c/"Program Files (x86)"/Steam/steamapps/common/"Tropico 4" \
        "$HOME/Library/Application Support/CrossOver/Bottles"/*/drive_c/"GOG Games"/"Tropico 4" \
        "$HOME/Library/Containers/com.isaacmarovitz.Whisky/Bottles"/*/drive_c/"Program Files (x86)"/Steam/steamapps/common/"Tropico 4" \
        "$HOME/Library/Containers/com.isaacmarovitz.Whisky/Bottles"/*/drive_c/"GOG Games"/"Tropico 4"
    do
        if is_game "$d"; then GAME="$d"; found=$((found + 1)); echo "Found the game: $d"; fi
    done
    if [ "$found" != 1 ]; then
        if [ "$found" = 0 ]; then echo "I did not find the game."; else echo "There is more than one copy."; fi
        echo "Run it again with the folder, for example:  sh \"$0\" \"/path/to/Tropico 4\""
        exit 1
    fi
fi
is_game "$GAME" || { echo "There is no Tropico4.exe in: $GAME"; exit 1; }

# Where a file of ours belongs in the game folder. Linux tells "Game" from "game" and the game does not, so a folder
# that is already there under another spelling is used, not doubled.
place() {
    dir="$GAME"; rest="$1"
    while [ -n "$rest" ]; do
        case "$rest" in
            */*) part=${rest%%/*}; rest=${rest#*/} ;;
            *) part=$rest; rest= ;;
        esac
        name=$(ls -A "$dir" 2>/dev/null | grep -ixF -- "$part" | head -n 1)
        dir="$dir/${name:-$part}"
    done
    printf '%s\n' "$dir"
}

count=0
list=$(cd "$FILES" && find . -type f | sed 's|^\./||')
while IFS= read -r rel; do
    to=$(place "$rel")
    if [ "$WHAT" = install ]; then
        mkdir -p "$(dirname "$to")"
        cp "$FILES/$rel" "$to"
        count=$((count + 1))
    elif [ -f "$to" ]; then
        rm -f "$to"
        count=$((count + 1))
        d=$(dirname "$to")
        while [ "$d" != "$GAME" ] && rmdir "$d" 2>/dev/null; do d=$(dirname "$d"); done    # (empty folders only)
    fi
done <<EOF
$list
EOF

if [ "$WHAT" = install ]; then
    echo "Installed $count files. Start the game, and see \"Steam Deck and Linux\" in README.txt for the UI Size."
else
    echo "Removed $count files. Your saves and settings are untouched."
fi
