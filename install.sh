#!/usr/bin/env bash
# Installs vishcmd so you can just type:  vishcmd commands.txt
#   ./install.sh        -> installs for your user  (~/.local/bin)
#   sudo ./install.sh   -> installs for everyone   (/usr/local/bin)

set -e

NAME="vishcmd"
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $EUID -eq 0 ]]; then
    DEST="/usr/local/bin"
else
    DEST="$HOME/.local/bin"
fi

mkdir -p "$DEST"
install -m 755 "$SRC_DIR/$NAME" "$DEST/$NAME"
echo "✔ Installed $NAME to $DEST/$NAME"

# Make sure the install folder is on PATH
case ":$PATH:" in
    *":$DEST:"*)
        echo "✔ Done. Try:  $NAME --help"
        ;;
    *)
        case "$(basename "${SHELL:-bash}")" in
            zsh) RC="$HOME/.zshrc" ;;
            *)   RC="$HOME/.bashrc" ;;
        esac
        LINE="export PATH=\"$DEST:\$PATH\""
        if ! grep -qsF "$LINE" "$RC"; then
            echo "$LINE" >> "$RC"
            echo "✔ Added $DEST to your PATH in $RC"
        fi
        echo "✔ Done. Restart your terminal (or run: source $RC), then try:  $NAME --help"
        ;;
esac
