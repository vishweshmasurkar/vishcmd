#!/bin/sh
# Installs vishcmd so you can just type:  vishcmd commands.txt
#
#   ./install.sh              install for your user  (~/.local/bin)
#   sudo ./install.sh         install for everyone   (/usr/local/bin)
#   ./install.sh --yes        install missing dependencies without asking
#   ./install.sh --no-deps    skip the dependency check
#
# Before installing, it checks what vishcmd needs and installs what is missing
# (apt, dnf, yum, pacman, zypper, apk, xbps, emerge, eopkg). Anything it cannot
# install by itself, it tells you how to install.
# This file is plain POSIX sh on purpose: it also runs where Bash is not installed yet.

set -u

NAME="vishcmd"
SRC_DIR=$(cd "$(dirname "$0")" && pwd)
YES=0
CHECK_DEPS=1

for arg in "$@"; do
    case "$arg" in
        -y|--yes)   YES=1 ;;
        --no-deps)  CHECK_DEPS=0 ;;
        -h|--help)  sed -n '2,12p' "$0"; exit 0 ;;
        *)          echo "Unknown option: $arg  (try --help)"; exit 1 ;;
    esac
done

if [ -t 1 ]; then
    GREEN=$(printf '\033[32m'); RED=$(printf '\033[31m'); YELLOW=$(printf '\033[33m')
    BOLD=$(printf '\033[1m');   RESET=$(printf '\033[0m')
else
    GREEN=""; RED=""; YELLOW=""; BOLD=""; RESET=""
fi
good() { printf '%s✔%s %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '%s!%s %s\n' "$YELLOW" "$RESET" "$*"; }
bad()  { printf '%s✘%s %s\n' "$RED" "$RESET" "$*"; }

# ----------------------------------------------------------------------
#  which distribution / package manager?
# ----------------------------------------------------------------------
OS_FILE="${VISHCMD_OS_RELEASE:-/etc/os-release}"

os_name() {
    if [ -r "$OS_FILE" ]; then
        ( . "$OS_FILE"; printf '%s' "${PRETTY_NAME:-${NAME:-Linux}}" )
    else
        printf 'Linux'
    fi
}

detect_pm() {
    PM=""
    if [ -e /etc/NIXOS ]; then PM="nix"; return 0; fi
    if [ -e /run/ostree-booted ] && command -v rpm-ostree >/dev/null 2>&1; then PM="rpm-ostree"; return 0; fi
    for p in apt dnf yum pacman zypper apk xbps-install emerge eopkg; do
        if command -v "$p" >/dev/null 2>&1; then PM="$p"; return 0; fi
    done
    return 1
}

# logical name -> package name for this package manager
pkg() {
    case "$1" in
        bash)       case "$PM" in emerge) echo app-shells/bash ;;      *) echo bash ;; esac ;;
        coreutils)  case "$PM" in emerge) echo sys-apps/coreutils ;;   *) echo coreutils ;; esac ;;
        sed)        case "$PM" in emerge) echo sys-apps/sed ;;         *) echo sed ;; esac ;;
        grep)       case "$PM" in emerge) echo sys-apps/grep ;;        *) echo grep ;; esac ;;
        util-linux) case "$PM" in emerge) echo sys-apps/util-linux ;;  *) echo util-linux ;; esac ;;
        procps)     case "$PM" in dnf|yum|pacman|xbps-install) echo procps-ng ;; emerge) echo sys-process/procps ;; *) echo procps ;; esac ;;
        git)        case "$PM" in emerge) echo dev-vcs/git ;;          *) echo git ;; esac ;;
        xdotool)    case "$PM" in emerge) echo x11-misc/xdotool ;;     *) echo xdotool ;; esac ;;
        *)          echo "$1" ;;
    esac
}

# ----------------------------------------------------------------------
#  what is there?
#  We test what vishcmd really uses, not the brand: GNU coreutils, uutils (the Rust
#  rewrite that Ubuntu 25.10+ ships) and others all pass as long as they do the job.
# ----------------------------------------------------------------------
have()      { command -v "$1" >/dev/null 2>&1; }
have_sbin() { have "$1" || [ -x "/usr/sbin/$1" ] || [ -x "/sbin/$1" ] || [ -x "/usr/local/sbin/$1" ]; }
have_bash4() { have bash && bash -c '[ "${BASH_VERSINFO:-0}" -ge 4 ]' 2>/dev/null; }

# first line of "tool --version" (for messages)
ver() {
    v=$("$1" --version 2>&1 | head -n 1)
    [ -n "$v" ] && printf '%s' "$v" || printf 'unknown version'
}

# gnu, uutils, or other (BusyBox ...)
flavor() {
    case "$("$1" --version 2>&1 | head -n 1)" in
        *uutils*)      echo uutils ;;
        *GNU*|*gnu*)   echo gnu ;;
        *)             echo other ;;
    esac
}

# does coreutils do everything vishcmd uses?  (date -d, stat -c, readlink -f, fractional sleep ...)
coreutils_ok() {
    [ "$(date -d '@1700000000' +%s 2>/dev/null)" = "1700000000" ] || return 1
    t=$(date -d '+5 seconds' +%s 2>/dev/null) || return 1
    case "$t" in ''|*[!0-9]*) return 1 ;; esac
    date '+%F %T' >/dev/null 2>&1 || return 1
    set -- $(stat -c '%s %U %a' / 2>/dev/null)
    [ "$#" -eq 3 ] || return 1
    [ "$(readlink -f / 2>/dev/null)" = "/" ] || return 1
    sleep 0.1 2>/dev/null || return 1
    [ "$(printf abcdefghij | cut -c1-3 2>/dev/null)" = "abc" ] || return 1
    printf x | cksum >/dev/null 2>&1 || return 1
    t=$(mktemp 2>/dev/null) || return 1
    rm -f "$t"
    ls -A / >/dev/null 2>&1 || return 1
    return 0
}

sed_ok() {
    f=$(mktemp 2>/dev/null) || return 1
    printf 'aXb\nk=v\n' > "$f"
    sed -i 's/X/-/' "$f" 2>/dev/null; r1=$?
    a=$(sed -n 's/^k=//p' "$f" 2>/dev/null)
    b=$(head -n 1 "$f")
    rm -f "$f"
    [ "$r1" -eq 0 ] && [ "$a" = "v" ] && [ "$b" = "a-b" ]
}

grep_ok() {
    f=$(mktemp 2>/dev/null) || return 1
    echo abc > "$f"
    printf abc | grep -qiE 'A(B)C' 2>/dev/null \
        && printf abc | grep -qsF b 2>/dev/null \
        && [ "$(grep -lE 'a.c' "$f" 2>/dev/null)" = "$f" ]
    r=$?
    rm -f "$f"
    return $r
}

# fills REQ_MISSING (must have, can be installed), REQ_BLOCKED (must have, but what is
# installed is not good enough and installing the same package won't help) and
# REC_MISSING (nice to have), as logical names
check_deps() {
    REQ_MISSING=""; REQ_BLOCKED=""; REC_MISSING=""
    have_bash4 || REQ_MISSING="$REQ_MISSING bash"
    coreutils_ok || case "$(flavor date)" in other) REQ_MISSING="$REQ_MISSING coreutils" ;; *) REQ_BLOCKED="$REQ_BLOCKED coreutils" ;; esac
    sed_ok       || case "$(flavor sed)"  in other) REQ_MISSING="$REQ_MISSING sed" ;;       *) REQ_BLOCKED="$REQ_BLOCKED sed" ;; esac
    grep_ok      || case "$(flavor grep)" in other) REQ_MISSING="$REQ_MISSING grep" ;;      *) REQ_BLOCKED="$REQ_BLOCKED grep" ;; esac
    have git                      || REC_MISSING="$REC_MISSING git"
    have_sbin runuser             || REC_MISSING="$REC_MISSING util-linux"
    have pgrep                    || REC_MISSING="$REC_MISSING procps"
    have xdotool                  || REC_MISSING="$REC_MISSING xdotool"
}

report_deps() {
    if have_bash4; then good "Bash 4 or newer"; else bad "Bash 4 or newer          (required: runs vishcmd)"; fi
    if coreutils_ok; then good "coreutils work: $(ver date)"; else bad "coreutils: 'date', 'stat' or 'readlink' lack something vishcmd needs ($(ver date))"; fi
    if sed_ok;  then good "sed works: $(ver sed)";   else bad "sed: lacks something vishcmd needs ($(ver sed))"; fi
    if grep_ok; then good "grep works: $(ver grep)"; else bad "grep: lacks something vishcmd needs ($(ver grep))"; fi
    if have git;               then good "git";                  else warn "git                     (needed for getsyc lines)"; fi
    if have_sbin runuser;      then good "runuser (util-linux)"; else warn "runuser (util-linux)   (getsyc under sudo)"; fi
    if have pgrep;             then good "pgrep (procps)";       else warn "pgrep (procps)          (kpalive: don't start a second copy)"; fi
    if have xdotool;           then good "xdotool";              else warn "xdotool                 (kpalive: minimize restarted windows on X11)"; fi

    # things no installer can add for you: information only
    if [ -d /run/systemd/system ]; then
        good "systemd is running"
    else
        warn "systemd is not running. 'autorun i|af' and 'kpalive' need it. Checking files, 'autorun in' and 'autorun t' still work."
    fi
    term_found=""
    for t in gnome-terminal ptyxis konsole xfce4-terminal mate-terminal kitty alacritty foot wezterm terminator lxterminal xterm x-terminal-emulator; do
        if have "$t"; then term_found="$t"; break; fi
    done
    if [ -n "$term_found" ]; then
        good "terminal app: $term_found"
    else
        warn "no terminal app found (only needed for the 't' option, e.g. on a desktop)"
    fi
}

# a tool is installed but is not good enough, and installing it again would change nothing
explain_blocked() {
    for t in $REQ_BLOCKED; do
        case "$t" in coreutils) tool=date ;; *) tool=$t ;; esac
        bad "$t: the installed one ($(ver "$tool")) is missing a feature vishcmd needs."
    done
    case " $REQ_BLOCKED " in
        *" coreutils "*)
            if [ "$PM" = "apt" ] && apt-cache show coreutils-from-gnu >/dev/null 2>&1; then
                echo "   Ubuntu lets you switch to GNU coreutils (apt asks you to confirm):"
                echo "      sudo apt install coreutils-from-gnu coreutils-from-uutils- --allow-remove-essential"
            else
                echo "   Install the GNU version of coreutils from your distribution, then run ./install.sh again."
            fi
            ;;
        *)
            echo "   Install the GNU version of:$REQ_BLOCKED, then run ./install.sh again."
            ;;
    esac
    echo "   Or run  ./install.sh --no-deps  to install vishcmd anyway."
}

# ----------------------------------------------------------------------
#  installing packages
# ----------------------------------------------------------------------
# run a command as root (directly, or with sudo / doas)
run_priv() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    elif have sudo; then
        sudo "$@"
    elif have doas; then
        doas "$@"
    else
        return 127
    fi
}

can_auto() {
    case "$PM" in
        apt|dnf|yum|pacman|zypper|apk|xbps-install|emerge|eopkg) return 0 ;;
        *) return 1 ;;
    esac
}

# the command a person would type
cmd_string() {
    p="$*"
    case "$PM" in
        apt)          echo "sudo apt-get update && sudo apt-get install -y $p" ;;
        dnf)          echo "sudo dnf install -y $p" ;;
        yum)          echo "sudo yum install -y $p" ;;
        pacman)       echo "sudo pacman -S --needed $p" ;;
        zypper)       echo "sudo zypper install $p" ;;
        apk)          echo "sudo apk add $p" ;;
        xbps-install) echo "sudo xbps-install -S $p" ;;
        emerge)       echo "sudo emerge --noreplace $p" ;;
        eopkg)        echo "sudo eopkg install $p" ;;
        rpm-ostree)   echo "sudo rpm-ostree install $p   (then reboot)" ;;
        nix)          echo "add to environment.systemPackages in /etc/nixos/configuration.nix:  $p   (then: sudo nixos-rebuild switch)" ;;
        *)            echo "install with your package manager: $p" ;;
    esac
}

do_install() {
    case "$PM" in
        apt)          run_priv apt-get update -qq; run_priv env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@" ;;
        dnf)          run_priv dnf install -y "$@" ;;
        yum)          run_priv yum install -y "$@" ;;
        pacman)       run_priv pacman -S --needed --noconfirm "$@" ;;
        zypper)       run_priv zypper --non-interactive install "$@" ;;
        apk)          run_priv apk add --update "$@" ;;
        xbps-install) run_priv xbps-install -Sy "$@" ;;
        emerge)       run_priv emerge --noreplace "$@" ;;
        eopkg)        run_priv eopkg install -y "$@" ;;
        *)            return 1 ;;
    esac
}

# ask yes/no (default yes). Reads from the keyboard even when the script is piped.
ask_yes() {
    printf '%s [Y/n] ' "$1"
    if [ -t 0 ]; then
        read -r ans
    elif ( exec </dev/tty ) 2>/dev/null; then
        read -r ans </dev/tty
    else
        echo
        return 1
    fi
    case "$ans" in n|N|no|NO) return 1 ;; *) return 0 ;; esac
}

ensure_deps() {
    detect_pm
    printf '%sChecking what vishcmd needs on %s ...%s\n' "$BOLD" "$(os_name)" "$RESET"
    check_deps
    report_deps
    echo

    ALL_MISSING="$REQ_MISSING$REC_MISSING"
    if [ -z "$ALL_MISSING" ] && [ -n "$REQ_BLOCKED" ]; then
        explain_blocked
        exit 1
    fi
    if [ -z "$ALL_MISSING" ]; then
        good "Everything vishcmd needs is already installed."
        echo
        return 0
    fi

    PKGS=""
    for d in $ALL_MISSING; do PKGS="$PKGS $(pkg "$d")"; done
    PKGS=${PKGS# }

    if [ -z "$PM" ]; then
        warn "I don't recognise the package manager on this system."
        echo "   Please install these: $PKGS"
        echo
    elif can_auto; then
        echo "Missing: $PKGS"
        echo "   I would run:  $(cmd_string "$PKGS")"
        go=0
        if [ "$YES" -eq 1 ]; then
            go=1
        elif ask_yes "Install them now?"; then
            go=1
        fi
        if [ "$go" -eq 1 ]; then
            if do_install $PKGS; then
                good "Installed."
            else
                bad "The automatic install did not work (no root rights, no network, or a different package name)."
                echo "   Please run this yourself:  $(cmd_string "$PKGS")"
            fi
        else
            echo "   Skipped. To install them yourself:  $(cmd_string "$PKGS")"
        fi
        echo
    else
        warn "This system can't install packages in the usual way ($PM), so please do it yourself:"
        echo "   $(cmd_string "$PKGS")"
        echo
    fi

    # look again
    check_deps
    if [ -n "$REQ_BLOCKED" ]; then
        explain_blocked
        exit 1
    fi
    if [ -n "$REQ_MISSING" ]; then
        bad "vishcmd can't work without:$REQ_MISSING"
        PKGS=""
        for d in $REQ_MISSING; do PKGS="$PKGS $(pkg "$d")"; done
        echo "   Install them with:  $(cmd_string "${PKGS# }")"
        echo "   Then run ./install.sh again. (Or use --no-deps to install anyway.)"
        exit 1
    fi
    if [ -n "$REC_MISSING" ]; then
        warn "Still missing (optional, vishcmd installs anyway):$REC_MISSING"
        echo
    fi
}

if [ "$CHECK_DEPS" -eq 1 ]; then
    ensure_deps
fi

# ----------------------------------------------------------------------
#  install vishcmd itself
# ----------------------------------------------------------------------
if [ "$(id -u)" -eq 0 ]; then
    DEST="/usr/local/bin"
else
    DEST="$HOME/.local/bin"
fi

mkdir -p "$DEST"
install -m 755 "$SRC_DIR/$NAME" "$DEST/$NAME" || { bad "Could not install to $DEST"; exit 1; }
good "Installed $NAME to $DEST/$NAME"

# make sure the install folder is on PATH
case ":$PATH:" in
    *":$DEST:"*)
        ;;
    *)
        case "$(basename "${SHELL:-sh}")" in
            zsh)  RC="$HOME/.zshrc" ;;
            fish) RC="" ;;
            *)    RC="$HOME/.bashrc" ;;
        esac
        if [ -z "$RC" ]; then
            warn "Your shell is fish. Add the folder with:  fish_add_path $DEST"
        else
            LINE="export PATH=\"$DEST:\$PATH\""
            if grep -qsF "$LINE" "$RC"; then
                echo "   $DEST is already set up in $RC. Restart your terminal so the command is found."
            elif ( echo "$LINE" >> "$RC" ) 2>/dev/null; then
                good "Added $DEST to your PATH in $RC"
                echo "   Restart your terminal (or run: . $RC) so the command is found."
            else
                warn "Could not write to $RC, so $DEST is not on your PATH yet. Add this line to your shell's startup file:"
                echo "   $LINE"
            fi
        fi
        ;;
esac

# another vishcmd earlier in PATH would hide this one
other=$(command -v "$NAME" 2>/dev/null || true)
if [ -n "$other" ] && [ "$other" != "$DEST/$NAME" ]; then
    warn "Another copy of $NAME is found first: $other"
    echo "   Remove it, or run $DEST/$NAME directly, to use the new version."
fi

echo "Done. Try:  $NAME -v"
