#!/usr/bin/env bash
# Removes vishcmd (run with sudo if you installed it with sudo)

NAME="vishcmd"
removed=0

# autorun jobs are systemd services; they are NOT removed automatically
if command -v "$NAME" >/dev/null 2>&1 && ! "$NAME" autorun --list 2>/dev/null | grep -q "No autorun jobs"; then
    echo "! You still have autorun jobs. Stop them first with:"
    echo "      $NAME autorun --list"
    echo "      $NAME autorun --stop FILE"
    echo "      (jobs you set up with sudo: use sudo for both commands)"
    echo
fi

for dir in "$HOME/.local/bin" "/usr/local/bin"; do
    if [[ -f "$dir/$NAME" ]]; then
        if rm -f "$dir/$NAME" 2>/dev/null; then
            echo "✔ Removed $dir/$NAME"
            removed=1
        else
            echo "✘ Could not remove $dir/$NAME (try: sudo ./uninstall.sh)"
        fi
    fi
done

(( removed )) || echo "vishcmd was not found."
