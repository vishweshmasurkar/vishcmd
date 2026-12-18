# vishcmd
vishcmd checks a text file of shell commands before running them. It flags syntax errors and missing commands in red, and only runs everything once every line shows a green check. Works with any number of commands. One-step install for Linux, no dependencies beyond Bash.



## How it works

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

## Options

| Command          | What it does        |
|------------------|---------------------|
| `vishcmd FILE`   | Check, then run     |
| `vishcmd -h`     | Show help           |
| `vishcmd -v`     | Show version        |

## Uninstall

```bash
./uninstall.sh        # or: sudo ./uninstall.sh
```

## Warning

`vishcmd` runs whatever is in your file with your permissions.
Only run files you trust.

## License

[MIT](LICENSE)
