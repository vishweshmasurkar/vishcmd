# Changelog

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
