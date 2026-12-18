#!/usr/bin/env bash
# Removes vishcmd (run with sudo if you installed it with sudo)

NAME="vishcmd"
removed=0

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
