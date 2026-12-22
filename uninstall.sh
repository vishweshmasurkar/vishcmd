#!/usr/bin/env bash
# Removes vishcmd (run with sudo if you installed it with sudo)

NAME="vishcmd"
removed=0

# autorun and keep-alive jobs are systemd / desktop entries; they are NOT removed automatically
if command -v "$NAME" >/dev/null 2>&1; then
    left=0
    # a job table starts with a STATE header; anything else (no jobs, no systemd, ...) means nothing to stop
    "$NAME" autorun --list 2>/dev/null | grep -q "^STATE" && left=1
    "$NAME" kpalive --list 2>/dev/null | grep -q "^STATE" && left=1
    if [[ $left -eq 1 ]]; then
        echo "! You still have autorun or keep-alive jobs. Stop them first with:"
        echo "      $NAME autorun --list     then   $NAME autorun --stop FILE"
        echo "      $NAME kpalive --list     then   $NAME kpalive --stop PROGRAM"
        echo "      (jobs you set up with sudo: use sudo for the autorun commands)"
        echo
    fi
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
