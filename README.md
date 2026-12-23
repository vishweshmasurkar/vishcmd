<img width="100" height="100" alt="windows-terminal" src="https://github.com/user-attachments/assets/3f040642-cf0c-4283-87d9-c3502b669b14" />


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

### What the installer checks first

Before installing, `install.sh` looks for everything vishcmd needs and **installs what is missing**
(it asks `[Y/n]` first; use `./install.sh --yes` to skip the question, or `--no-deps` to skip the check).

| Tool | Needed for |
|---|---|
| Bash 4+, coreutils, sed, grep | **required** — vishcmd itself. The installer tests that they can do what vishcmd needs, so GNU coreutils **and** the Rust *uutils* coreutils (the default on Ubuntu 25.10+ and 26.04, so also Kubuntu) both pass; on Alpine the BusyBox versions are replaced |
| `git` | `getsyc` lines |
| `runuser` (util-linux) | `getsyc` under `sudo` |
| `pgrep` (procps) | `kpalive`: don't start a second copy |
| `xdotool` | `kpalive`: minimize a restarted window on X11 |

It uses your system's package manager, and if it can't install something it prints the exact command for your distro:

| Distro family | Examples | Package manager |
|---|---|---|
| Debian | Debian, Ubuntu, Linux Mint, Pop!_OS, Zorin OS, elementary OS, MX Linux, Kali, Raspberry Pi OS | `apt` |
| Fedora / Red Hat | Fedora, RHEL, Rocky, AlmaLinux, CentOS Stream, Oracle Linux, Amazon Linux, Nobara | `dnf` / `yum` |
| Arch | Arch, Manjaro, EndeavourOS, Garuda, CachyOS | `pacman` |
| openSUSE | Leap, Tumbleweed | `zypper` |
| Alpine | Alpine | `apk` |
| Void | Void | `xbps-install` |
| Gentoo | Gentoo | `emerge` |
| Solus | Solus | `eopkg` |
| Immutable | Fedora Silverblue / Kinoite, Bazzite, openSUSE MicroOS | tells you the `rpm-ostree` command (needs a reboot) |
| NixOS | NixOS | tells you what to add to `configuration.nix` |

Two things no installer can add for you, so it only tells you: **systemd** (needed for `autorun i|af` and `kpalive`; checking files,
`autorun in` and `autorun t` work without it) and a **terminal app** (only for the `t` option).
The installer is plain POSIX `sh`, so it also runs on a minimal system where Bash isn't installed yet.

If a tool is installed but really isn't good enough (for example an old uutils on Ubuntu), the installer says so and, on Ubuntu,
prints the command to switch to GNU coreutils: `sudo apt install coreutils-from-gnu coreutils-from-uutils- --allow-remove-essential`.
`./install.sh --no-deps` installs vishcmd anyway.
vishcmd also works with `sudo-rs`, which replaced `sudo` on Ubuntu 25.10+.

## Use

```bash
vishcmd commands.txt
```

`vishcmd -v` shows the version, the copyright and the project link:

```
vishcmd 1.3.1
  It is a one-step Linux install, Bash + systemd only. It checks a text file of shell commands before running them.
  Copyright (C) 2026 Vishwesh Masurkar
  See https://github.com/vishweshmasurkar/vishcmd for more information.
```

Try the included example:

```bash
vishcmd example.txt
```

### File format

- One command per line (as many lines as you like)
- Blank lines and lines starting with `#` are ignored
- Each command must fit on one line (use `;` or `&&` to chain)
- **Every line runs on its own.** A lone `cd DIR` or `export X=1` does not carry over to the next line (vishcmd warns you).
  Write `cd DIR && your-command` instead.
- Files saved on Windows (CR+LF line endings) work too; vishcmd tells you how to clean the file.

### What gets checked

- Shell syntax (unclosed quotes, broken pipes, etc.)
- That the command actually exists on your system — including the real command behind `sudo`, `nohup`, `env`, `time` …
- For `getsyc` lines: the URL, the folder, and that `git` is installed (see below)
- Whether a line **needs sudo** (see below)

### Does it need sudo?

vishcmd tells you when something probably needs sudo, so you aren't left guessing:

- **Commands in your file.** Lines that usually need root (`apt`, `dnf`, `mount`, `systemctl restart`, `useradd`, …) get a yellow
  `[!] … usually needs sudo` note when you are not running with sudo. It is only a note, and the file still runs.
- **After a failure.** If a command fails and it looks permission-related (a root-only program, or a path like `/etc`),
  vishcmd adds `[!] This command failed and may need sudo. Try: sudo vishcmd FILE`. Ordinary failures get no hint.
- **vishcmd's own actions.** A `getsyc` folder you can't write to is a red error that says so (and nothing runs).
  Setting up or removing jobs in protected places, the one-time `loginctl enable-linger` step, and removing a job
  that was set up with `sudo` all tell you to use `sudo`.
- Running with `sudo` turns all of these notes off.

## getsyc — keep a git repo up to date

Put a `getsyc` line in your commands file:

```
getsyc https://github.com/vishweshmasurkar/vishcmd dir ~/Downloads/vishcmd
```

- Folder doesn't exist yet → the repo is **cloned** into it.
- Folder already holds that repo → it is **updated** (`git pull --ff-only`).
- Folder already has **your own files but no repo** (for example `~/Documents`) → the repo is **added into it** and **all your files are kept**.
  If one of your files would be overwritten by a file from the repo, nothing is changed and you get a red error.
  `git status` in such a folder hides your other files, so it stays readable.
- Folder already holds a **different repo** → this repo goes into a **subfolder named after it**, so you can keep many repos in one place:

  ```
  getsyc https://github.com/vishweshmasurkar/apple-bcm-firmware dir ~/Documents
  getsyc https://github.com/bartobri/no-more-secrets            dir ~/Documents   # ends up in ~/Documents/no-more-secrets
  ```
- Your local changes are **never overwritten**. If an update can't be applied cleanly, you get a red error instead.
- With `sudo`, git runs as the **owner of the folder**, so files in your home folder don't end up owned by root.
- Checked before anything runs: valid URL, `git` installed, the folder is not a file and not `/`, and you can write to it (or you use `sudo`).
- `getsync` works as an alias. `~` means your home folder, and a path with spaces can be put in quotes.
- Accepted URLs: `https://`, `http://`, `ssh://`, `git://`, `file://`, and `git@host:user/repo`.

## Autorun

Run a file on a schedule, once after a while, at login, or in a new terminal window — or combine them.

| Word | Meaning |
|---|---|
| `i INTERVAL` | **i**nterval: run **every** INTERVAL |
| `af INTERVAL` | run once, **af**ter INTERVAL |
| `in` | run at every log**in** |
| `t` | open a new **t**erminal window and run the file in it |

| Command | What happens |
|---|---|
| `vishcmd autorun i 1h commands.txt` | Runs now, then **every hour**, in the background. Starts again after every reboot. |
| `vishcmd autorun af 1h commands.txt` | Runs **once, after 1 hour**. Then the job removes itself. |
| `vishcmd autorun in commands.txt` | Runs at every login. |
| `vishcmd autorun t commands.txt` | Opens a new terminal window and runs the file in it, once. |
| `vishcmd autorun in t commands.txt` | At every login, opens a new terminal window and runs the file. |
| `vishcmd autorun i 1h t commands.txt` | Every hour, opens a new terminal window and runs the file. |
| `vishcmd autorun af 1h t commands.txt` | After 1 hour, opens a new terminal window and runs the file, once. |

A bare interval like `vishcmd autorun 1h commands.txt` is not accepted: say `i 1h` (every) or `af 1h` (once, after).

Intervals:

| Unit  | Meaning          | Example |
|-------|------------------|---------|
| `s`   | seconds          | `30s`   |
| `min` | minutes          | `15min` |
| `h`   | hours            | `1h`    |
| `d`   | days             | `2d`    |
| `m`   | months (30 days) | `1m`    |

### `af` — run once, after a while

- The due time is fixed when you set it up (now + the interval) and **survives reboots**.
- If the computer is **off or restarted when it was due**, the job runs **as soon as the computer is back on**.
  If it restarts earlier, it keeps waiting for the time that is left (not a fresh hour).
- With `t`, if no desktop is running yet at that moment, it waits for one (the job is not used up).
- After it has run, the job removes itself. `af` can't be combined with `i` or `in`.

### `in` — run at login

- Works for **desktop logins** and for **SSH / console logins**.
- Runs **once per login session**, even if the desktop and your shell both trigger it.
- Run it normally and it is set up for **you**. Run it with `sudo` and it is set up for **every user on the machine**:

  ```bash
  sudo vishcmd autorun in commands.txt
  ```

  For a machine-wide job, keep the file somewhere every user can read (for example `/opt`).
- `sudo -i` / `sudo -s` shells are not treated as logins.
- `in` runs once per login, so it can't be combined with `i` or `af`.

### `t` — terminal window

- Opens a **new terminal window**, runs the file, and keeps the window open until you press Enter.
- With `i`, a **new window opens for every run**.
- Needs a desktop session. With `in t`, the window is opened by your **desktop's autostart**, so SSH/console logins
  (which have no desktop) skip it quietly and note that in the log. If the terminal app fails to open a window,
  vishcmd tries 3 times and logs the error.
- Finds your terminal app automatically: `$TERMINAL` first, then GNOME Terminal, Ptyxis, Konsole, Xfce Terminal,
  MATE Terminal, kitty, Alacritty, foot, WezTerm, Terminator, LXTerminal, xterm.
- With `sudo`, `t` on its own still opens the window as **you**, not as root. `i … t` and `af … t` can't be used with `sudo`,
  because windows belong to a desktop user.

### Manage your jobs

```bash
vishcmd autorun --list              # all your autorun jobs
vishcmd autorun --stop commands.txt # remove the job(s) for that file
```

`--list` and `--stop` work on the jobs of whoever runs them. Jobs made with `sudo` are machine-wide:
a normal `--list` points you to them, and `sudo vishcmd autorun --list` shows them.

If a login job doesn't seem to run, look at its log (the path is printed when you set it up, usually
`~/.local/state/vishcmd/…-login.log`). Every login attempt writes a line saying where it came from and why it ran or was skipped.

Want it only in the current terminal (no background, no reboot survival)?

```bash
vishcmd autorun --foreground i 1h commands.txt     # repeat; Ctrl+C to stop
vishcmd autorun --foreground af 1h commands.txt    # wait, run once, done
vishcmd autorun --foreground i 1h t commands.txt   # a new window each run
```

### How it works

- **`i` and `af` jobs** use **systemd**, which almost every modern Linux has. A normal user gets a *user* job
  (and "linger" is switched on so it can start at boot before login; if that needs admin rights, vishcmd tells you the one
  command to run). With `sudo` it becomes a system job and your commands run as root. No systemd? Use `--foreground`.
- **Login jobs** (`in`) don't need systemd. They use two standard hooks: an
  [XDG autostart](https://specifications.freedesktop.org/autostart-spec/latest/) entry (desktop logins) and a login-shell
  profile hook (SSH / console). vishcmd makes sure the job runs only once per session.
- The file is **re-checked before every run**, so you can edit it any time. If a check fails, nothing runs that round.
- Output of background jobs goes to a log file (the path is printed when you set the job up):
  `~/.local/state/vishcmd/` for user jobs, `/var/log/vishcmd/` for `sudo` jobs. Logs are not rotated.

## kpalive — keep a program running

```bash
vishcmd kpalive qbittorrent
```

vishcmd does whatever it takes to keep the program running: **after a reboot, after sleep, and whenever it quits, crashes or is killed.**

- It sets up a **systemd user job** that never gives up restarting the program (a few seconds after it stops).
- **Desktop programs** (like `qbittorrent`) start when you log in to your desktop; the job waits for the desktop if it isn't up yet.
  **Background programs** (like `qbittorrent-nox`) start at boot, even before you log in.
  vishcmd guesses which kind it is from the program's desktop entry; override with `--gui` or `--headless`.
- **Sleep and wake:** programs keep running through sleep. If one died meanwhile, it is restarted.
- **If you close its window (click X):** the program quits, so vishcmd brings it straight back — **minimized** when the desktop
  allows it (X11 with `xdotool`). On Wayland no program may minimize another program's window, so it comes back as a normal window.
  For a real "close to the background", turn on the program's own *close to tray* option, or use the headless version
  (`vishcmd kpalive qbittorrent-nox`), which has no window at all.
- **Already running?** If you started it yourself, vishcmd waits, and takes over when you quit it. It never runs two copies.
- **Not installed?** vishcmd does not install programs behind your back. It tells you the install command for your distro, e.g. `sudo apt install qbittorrent`.
- **No sudo needed.** (Run with `sudo` and it still works for you, not for root.) Needs **systemd**; on a system without it vishcmd says so.

```bash
vishcmd kpalive qbittorrent-nox --webui-port=8081   # arguments after the program name go to the program
vishcmd kpalive --list                              # your keep-alive jobs
vishcmd kpalive --stop qbittorrent                  # stop keeping it alive (it can now be closed for real)
```

Options: `--gui` / `--headless` (force the kind), `--no-minimize` (let a restarted window appear normally).
The log is at `~/.local/state/vishcmd/kpalive-vishcmd-NAME.service.log`.

## Options

| Command                                          | What it does                                |
|--------------------------------------------------|---------------------------------------------|
| `vishcmd FILE`                                   | Check, then run                             |
| `vishcmd autorun i INTERVAL [t] FILE`            | Check, run, repeat, survive reboots         |
| `vishcmd autorun af INTERVAL [t] FILE`           | Run once, after INTERVAL (survives reboots) |
| `vishcmd autorun in [t] FILE`                    | Run at every login                          |
| `vishcmd autorun t FILE`                         | Run once in a new terminal window           |
| `vishcmd autorun --list`                         | List autorun jobs                           |
| `vishcmd autorun --stop FILE`                    | Remove the job(s) for a file                |
| `vishcmd autorun --foreground i\|af INTERVAL [t] FILE` | Same, in this terminal only          |
| `vishcmd kpalive PROGRAM [ARGS]`                 | Keep a program running (reboot, sleep, crash) |
| `vishcmd kpalive --list`                         | List keep-alive jobs                        |
| `vishcmd kpalive --stop PROGRAM`                 | Stop keeping a program alive                |
| `vishcmd -h`                                     | Show help                                   |
| `vishcmd -v`                                     | Show version, copyright and project link    |

## Uninstall

Stop your autorun jobs first (`vishcmd autorun --list`, then `--stop FILE`; use `sudo` for jobs made with `sudo`), then:

```bash
./uninstall.sh        # or: sudo ./uninstall.sh
```

## Warning

`vishcmd` runs whatever is in your file with your permissions.
Only run files you trust.

## Credits

vishcmd is a small Bash script that stands on the shoulders of these projects.
Thank you to everyone who builds and maintains them.

**What vishcmd is built with**

- [GNU Bash](https://www.gnu.org/software/bash/) — the shell vishcmd is written in
- [GNU Coreutils](https://www.gnu.org/software/coreutils/) — `date`, `sleep`, `readlink`, `cksum`, `install` and friends
- [GNU sed](https://www.gnu.org/software/sed/) and [GNU grep](https://www.gnu.org/software/grep/) — text handling
- [systemd](https://systemd.io/) — repeating jobs that survive a reboot (`systemctl`, `loginctl`)
- [Git](https://git-scm.com/) — powers `getsyc`
- [util-linux](https://github.com/util-linux/util-linux) — `setsid`, `runuser`
- [procps-ng](https://gitlab.com/procps-ng/procps) — `pgrep`, used by `kpalive`
- [xdotool](https://github.com/jordansissel/xdotool) — minimizes restarted windows on X11
- [uutils coreutils](https://github.com/uutils/coreutils) and [sudo-rs](https://github.com/trifectatechfoundation/sudo-rs) — the Rust replacements Ubuntu 25.10+ ships; vishcmd is tested to work with them
- [freedesktop.org XDG Autostart](https://specifications.freedesktop.org/autostart-spec/latest/) — run at desktop login

**Terminal apps that `t` can open** (none are bundled; vishcmd uses whichever you have)

[GNOME Terminal](https://wiki.gnome.org/Apps/Terminal) ·
[Ptyxis](https://gitlab.gnome.org/chergert/ptyxis) ·
[Konsole](https://konsole.kde.org/) ·
[Xfce Terminal](https://docs.xfce.org/apps/xfce4-terminal/start) ·
[MATE Terminal](https://github.com/mate-desktop/mate-terminal) ·
[kitty](https://sw.kovidgoyal.net/kitty/) ·
[Alacritty](https://alacritty.org/) ·
[foot](https://codeberg.org/dnkl/foot) ·
[WezTerm](https://wezfurlong.org/wezterm/) ·
[Terminator](https://gnome-terminator.org/) ·
[LXTerminal](https://github.com/lxde/lxterminal) ·
[xterm](https://invisible-island.net/xterm/)

## License

[MIT](LICENSE)

MIT is one of the most permissive open-source licenses. Use vishcmd for anything you like, personal or commercial. Copy it, change it, share it. Just keep the copyright notice.
