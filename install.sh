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
# ----------------------------------------------------------------------
have()      { command -v "$1" >/dev/null 2>&1; }
have_sbin() { have "$1" || [ -x "/usr/sbin/$1" ] || [ -x "/sbin/$1" ] || [ -x "/usr/local/sbin/$1" ]; }
is_gnu()    { "$@" --version 2>/dev/null | grep -qi 'gnu'; }
have_bash4() { have bash && bash -c '[ "${BASH_VERSINFO:-0}" -ge 4 ]' 2>/dev/null; }

# fills REQ_MISSING (must have) and REC_MISSING (nice to have), as logical names
check_deps() {
    REQ_MISSING=""; REC_MISSING=""
    have_bash4                    || REQ_MISSING="$REQ_MISSING bash"
    { is_gnu date && is_gnu stat; } || REQ_MISSING="$REQ_MISSING coreutils"
    is_gnu sed                    || REQ_MISSING="$REQ_MISSING sed"
    is_gnu grep                   || REQ_MISSING="$REQ_MISSING grep"
    have git                      || REC_MISSING="$REC_MISSING git"
    have_sbin runuser             || REC_MISSING="$REC_MISSING util-linux"
    have pgrep                    || REC_MISSING="$REC_MISSING procps"
    have xdotool                  || REC_MISSING="$REC_MISSING xdotool"
}

report_deps() {
    have_bash4                       && good "Bash 4 or newer" || bad "Bash 4 or newer          (required: runs vishcmd)"
    { is_gnu date && is_gnu stat; }  && good "GNU coreutils"   || bad "GNU coreutils           (required: date, stat, readlink ...)"
    is_gnu sed                       && good "GNU sed"         || bad "GNU sed                 (required)"
    is_gnu grep                      && good "GNU grep"        || bad "GNU grep                (required)"
    have git                         && good "git"             || warn "git                     (needed for getsyc lines)"
    have_sbin runuser                && good "runuser (util-linux)" || warn "runuser (util-linux)   (getsyc under sudo)"
    have pgrep                       && good "pgrep (procps)"  || warn "pgrep (procps)          (kpalive: don't start a second copy)"
    have xdotool                     && good "xdotool"         || warn "xdotool                 (kpalive: minimize restarted windows on X11)"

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
            if ! grep -qsF "$LINE" "$RC"; then
                echo "$LINE" >> "$RC"
                good "Added $DEST to your PATH in $RC"
            fi
            echo "   Restart your terminal (or run: . $RC) so the command is found."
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
