# vishcmd

Run commands from a text file — safely.

`vishcmd` checks every line of your file **before** running anything.
If a line has a problem it shows a red **[✘] Error** with the reason and runs nothing.
If everything is fine it shows a green **[✔] Correct**, then runs the commands in order.

## Install

```bash
git clone https://github.com/vishweshmasurkar/vishcmd.git
cd vishcmd
./install.sh
```

- `./install.sh` installs for your user (`~/.local/bin`).
- `sudo ./install.sh` installs for everyone (`/usr/local/bin`).

If needed, the installer adds the folder to your `PATH`. Restart your terminal afterwards.

## Use

```bash
vishcmd commands.txt
```

Try the included example:

```bash
vishcmd example.txt
```

### File format

- One command per line (as many lines as you like)
- Blank lines and lines starting with `#` are ignored
- Each command must fit on one line (use `;` or `&&` to chain)

### What gets checked

- Shell syntax (unclosed quotes, broken pipes, etc.)
- That the command actually exists on your system

## Autorun

Run a file now, then again on a schedule — and keep doing it after reboots:

```bash
vishcmd autorun 1h commands.txt
```

| Unit  | Meaning            | Example |
|-------|--------------------|---------|
| `s`   | seconds            | `30s`   |
| `min` | minutes            | `15min` |
| `h`   | hours              | `1h`    |
| `d`   | days               | `2d`    |
| `m`   | months (30 days)   | `1m`    |

- It runs **immediately**, then repeats every interval, in the **background**.
- It **starts again after every reboot** (once at startup, then every interval).
- The file is **re-checked on every run**, so you can edit it any time.
- If a check fails, nothing runs that round and it tries again next interval.
- Output goes to a log file (the path is printed when you set it up).

Manage your jobs:

```bash
vishcmd autorun --list              # see all jobs and whether they are active
vishcmd autorun --stop commands.txt # stop and remove a job
```

Just want it in the current terminal (no background, no reboot survival)?

```bash
vishcmd autorun --foreground 1h commands.txt   # Ctrl+C to stop
```

### How the reboot part works

Autorun uses **systemd**, which almost every modern Linux (Ubuntu, Debian, Fedora, Arch, Mint…) has.

- Run normally, it makes a *user* job in `~/.config/systemd/user/` and turns on
  "linger" so it can start at boot even before you log in.
  If it cannot turn linger on by itself it tells you to run
  `sudo loginctl enable-linger $USER`.
- Run with `sudo`, it makes a *system* job in `/etc/systemd/system/` and your commands run as root.
- No systemd (some containers, WSL without systemd)? Use `--foreground` instead.

Logs: `~/.local/state/vishcmd/` (user jobs) or `/var/log/vishcmd/` (sudo jobs).
They are not rotated, so delete them now and then if your commands print a lot.

## Options

| Command                                  | What it does                              |
|------------------------------------------|-------------------------------------------|
| `vishcmd FILE`                           | Check, then run                           |
| `vishcmd autorun INTERVAL FILE`          | Check, run, repeat, survive reboots       |
| `vishcmd autorun --list`                 | List autorun jobs                         |
| `vishcmd autorun --stop FILE`            | Remove an autorun job                     |
| `vishcmd autorun --foreground INTERVAL FILE` | Repeat in this terminal only          |
| `vishcmd -h`                             | Show help                                 |
| `vishcmd -v`                             | Show version                              |

## Uninstall

Stop your autorun jobs first (`vishcmd autorun --list`, then `--stop FILE`), then:

```bash
./uninstall.sh        # or: sudo ./uninstall.sh
```

## Warning

`vishcmd` runs whatever is in your file with your permissions.
Only run files you trust.

## License

[MIT](LICENSE)

