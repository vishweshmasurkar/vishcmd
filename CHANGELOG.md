# Changelog

## 1.1.0
- New: `vishcmd autorun INTERVAL FILE` runs a file now and then every INTERVAL
  (units: s, min, h, d, m = 30 days), in the background, and starts again after every reboot.
- New: `vishcmd autorun --list` and `vishcmd autorun --stop FILE`.
- New: `vishcmd autorun --foreground INTERVAL FILE` for a terminal-only schedule.
- The file is re-checked on every run.
- Job output is written to a log file; colors turn off automatically when output is redirected.

## 1.0.0
- First release: check a file of commands, then run them.
