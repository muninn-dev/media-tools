#!/bin/bash
# install.sh: copies media-import, media-organize and media-setup to
# ~/.local/bin (or the folder given as the first argument).
# An existing file with the same name is only replaced after you say yes.
set -u
DEST="${1:-$HOME/.local/bin}"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$DEST" || exit 1
for F in media-import media-organize media-setup; do
    if [ -e "$DEST/$F" ] && ! cmp -s "$HERE/$F" "$DEST/$F"; then
        read -rp "$DEST/$F already exists and is different. Replace it? [y/N] " A
        case "$A" in y|Y) ;; *) echo "  Skipped $F."; continue ;; esac
    fi
    install -m 755 "$HERE/$F" "$DEST/$F" && echo "  Installed $DEST/$F"
done
case ":$PATH:" in *":$DEST:"*) ;; *) echo "Note: $DEST is not in your PATH." ;; esac
echo "Run media-setup (or just media-import) to choose your settings."
