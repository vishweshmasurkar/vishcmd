# Changelog

## 1.3.1
- Fix: the installer refused Ubuntu 25.10 / 26.04 (including Kubuntu) with "vishcmd can't work without: coreutils".
  Those systems ship the Rust *uutils* coreutils, and the installer demanded the GNU label (which reinstalling `coreutils` can never provide).
  It now tests what vishcmd really uses (`date -d`, `stat -c`, `readlink -f` ...), so GNU and uutils both pass.
  If a tool really isn't good enough, it says so and (on Ubuntu) prints the exact command to switch to GNU coreutils.
- Fix: the installer printed "Added ... to your PATH" even when it could not write to `~/.bashrc`; it now warns and shows the line to add.
- Fix: `sudo -H` is no longer used (not every sudo, such as sudo-rs, is guaranteed to have it); `HOME` is passed explicitly instead.
- Improve: `autorun i|af` explain clearly when `date` can't do date arithmetic (BusyBox), with the install command.
- Verified against uutils coreutils 0.10.0 (the version in Ubuntu 26.04 updates): every command vishcmd uses behaves like GNU's,
  and job names are identical, so jobs survive switching between GNU and uutils.

## 1.3.0
- New: `vishcmd kpalive PROGRAM [ARGS]` keeps a program running after a reboot, after sleep, and whenever it quits,
  crashes or is killed (a systemd user job that never gives up). Desktop programs start at desktop login, background
  programs at boot. A closed window is restarted minimized (X11 + xdotool). It waits if you already started the program yourself.
  Also `kpalive --list` and `kpalive --stop PROGRAM`. If the program isn't installed, it prints the install command for your distro.
- New: `install.sh` checks every dependency first and installs what is missing (apt, dnf, yum, pacman, zypper, apk, xbps, emerge,
  eopkg); for rpm-ostree, NixOS and unknown systems it prints exact instructions. Options `--yes` and `--no-deps`.
  The installer is now plain POSIX sh, so it runs where Bash isn't installed yet.
- New: `vishcmd -v` also shows the copyright and the project link.
- Fix: files with Windows line endings (CR+LF) no longer fail with "command not found".
- Fix: the real command behind `sudo`, `nohup`, `env`, `time` ... is checked too (and `sudo` can reach /usr/sbin).
- Fix: a lone `cd` / `export` line now gets a note, because every line runs on its own.
- Fix: absurdly large intervals are rejected instead of overflowing; unknown options (`vishcmd --bogus`) are errors and `--` is understood.
- Fix: log files are trimmed to the last 2000 lines once they pass 1 MB.
- Fix: "git/terminal not installed" messages now name the install command for your distro.
- The installer warns when another copy of vishcmd earlier in PATH would hide the new one, and handles fish and zsh.
## 1.2.0
- New: `vishcmd autorun in FILE` runs a file at every login (desktop and SSH/console logins).
  With `sudo` it is set up for every user on the machine. Runs once per login session.
- New: `vishcmd autorun t FILE` opens a new terminal window and runs the file in it.
  Works with `i` (every) and with login (`in t`).
- New: `i` (every) and `af` (once, after) introduce an interval: `autorun i 1h FILE`, `autorun af 1h FILE`.
  `af` survives reboots and, if the computer was off when it was due, runs as soon as it is back on.
  A bare interval (`autorun 1h FILE`) is no longer accepted.
- New: `getsyc URL dir FOLDER` line for commands files: clones a git repo, or updates it if it is already there.
  A folder that already has files (like `~/Documents`) gets the repo added and every file is kept;
  a folder that already holds a different repo gets this one in a subfolder named after it.
  With `sudo`, git runs as the folder's owner so nothing is left owned by root.
- New: "needs sudo" notices: a note for lines that usually need root, a hint after a permission-looking failure,
  and clear messages when vishcmd's own actions need sudo.
- Fix: `in t` now opens its window from the desktop autostart only. A login shell could fire first on Xorg desktops,
  open the window before the desktop was ready, and use up that login. A failed window is retried 3 times and logged.
- `autorun --list` and `--stop` now cover repeating, one-time and login jobs, and point to machine-wide (sudo) jobs.
- `autorun --foreground` accepts `i`, `af` and `t`.
- License and README now credit the author and the projects vishcmd builds on.

## 1.1.0
- New: `vishcmd autorun INTERVAL FILE` runs a file now and then every INTERVAL
  (units: s, min, h, d, m = 30 days), in the background, and starts again after every reboot.
- New: `vishcmd autorun --list` and `vishcmd autorun --stop FILE`.
- New: `vishcmd autorun --foreground INTERVAL FILE` for a terminal-only schedule.
- The file is re-checked on every run.
- Job output is written to a log file; colors turn off automatically when output is redirected.

## 1.0.0
- First release: check a file of commands, then run them.
