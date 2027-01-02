# dotfiles

<p align="center">
<img alt="dotfiles: every new computer feels like home. A panda unpacks a moving box beside an open laptop, and tools float out of it." src=".github/assets/banner.webp" width="100%">
</p>

[![ubuntu](https://img.shields.io/github/actions/workflow/status/1995parham/dotfiles/install.yaml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=ubuntu)](https://github.com/1995parham/dotfiles/actions/workflows/install.yaml)
[![macos](https://img.shields.io/github/actions/workflow/status/1995parham/dotfiles/install-macos.yaml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=macos)](https://github.com/1995parham/dotfiles/actions/workflows/install-macos.yaml)
[![lint](https://img.shields.io/github/actions/workflow/status/1995parham/dotfiles/sh-lint.yaml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=lint)](https://github.com/1995parham/dotfiles/actions/workflows/sh-lint.yaml)
[![Since 2014](https://img.shields.io/badge/since-2014-FFC53D?style=flat-square)](https://github.com/1995parham/dotfiles/commits/main)
[![License: GPL-2.0](https://img.shields.io/badge/license-GPL--2.0-F0527A?style=flat-square)](LICENSE)

The settings of my computers, and the scripts that install them. One command sets up one tool, the same way on macOS, Arch and Ubuntu. I have kept them since 2014, and the repository is a template, so you can start your own from it.

- 🧩 **One script for each tool.** `./start.sh neovim` installs Neovim and links its settings. There are about 180 such scripts, and you run only the ones you want.
- 💻 **The same command everywhere.** The scripts use Homebrew, `pacman` or `apt`, whichever your computer has, and some also know Void Linux and Termux.
- 🔗 **Links, not copies.** Your settings are links into this repository, so a change is one `git diff` away.
- ✅ **Tested on a clean machine.** CI installs the base set on a fresh Ubuntu on every push, and on macOS every week.

## Quick start

> [!WARNING]
> The scripts replace settings that you already have with links. They ask first, but `-y` answers yes to every question, so make a backup of your own dotfiles.

**1. Get it.** You need Git and Bash 4 or later.

```bash
git clone https://github.com/1995parham/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
```

**2. On a Mac, install Homebrew first.** The Bash that comes with macOS is too old, and this installs a newer one. Open a new terminal afterwards.

```bash
./start.sh brew
```

**3. Install the base tools, then link the settings.**

```bash
./start.sh env
./install.sh
```

**4. Add what you like.** `./start.sh list` shows every script with a short description.

```bash
./start.sh git      # your name, your email and a good set of defaults
./start.sh font     # fonts for the terminal
./start.sh neovim   # Neovim with ElieVIM
```

To start from an empty disk, [archinstall](archinstall) has my Arch Linux setup.

## What's inside

| | Tools |
| --- | --- |
| 🐚 **Shell** | zsh, bash, fish, [starship](https://starship.rs), tmux with tmuxp |
| 🖥️ **Terminals** | [Elabrava](https://github.com/1995parham/elabrava), Ghostty, Alacritty, iTerm2 |
| ✏️ **Editors** | Neovim with [ElieVIM](https://github.com/1995parham/elievim), Vim, VS Code, Zed |
| 🤖 **AI agents** | Claude Code, Codex, OpenCode, Ollama |
| 🧑‍💻 **Languages** | Go, Python, Node.js, TypeScript, Rust, Java, C, Swift, Zig, PHP, .NET |
| 📦 **Containers and cloud** | Docker, Podman, kind, minikube, k9s, AWS, Google Cloud, Terraform |
| 🪟 **Linux desktop** | Hyprland, Sway, Bluetooth with BlueZ, Plymouth, dracut |
| 🍎 **macOS** | system preferences, and hardening with Gatekeeper, the firewall and Objective-See's tools |
| 🎧 **Media and chat** | mpv, mpd, cmus, Discord, Telegram, Signal, Slack |
| 🔐 **Security** | 1Password, GnuPG, age, sops, SSH keys in the Secure Enclave |

## How it works

```mermaid
flowchart LR
  you(["./start.sh neovim"]) --> script["scripts/neovim.sh"]
  script --> mac["Homebrew"] & arch["pacman or AUR"] & ubuntu["apt or snap"]
  mac & arch & ubuntu --> link["link the settings"]
  link --> host["hosts/&lt;name&gt;<br>changes for one computer"]
  classDef start fill:#FFC53D,stroke:#8A5A00,color:#1E1B4B
  classDef script fill:#8B5CF6,stroke:#4C1D95,color:#fff
  classDef pm fill:#22B8CF,stroke:#0B5563,color:#06262C
  classDef done fill:#5FE0A8,stroke:#0B7A4B,color:#0B2E20
  class you start
  class script script
  class mac,arch,ubuntu pm
  class link,host done
```

- `start.sh` runs one script: it finds the package manager, installs the tool, and links its settings.
- `install.sh` links the small set that every computer gets: tmux, Vim, `~/bin`, curl, wget and a few more.
- `hosts/` holds what only one computer needs.
- The functions behind the scripts are a library of their own, [dotfiles.lib](https://github.com/1995parham/dotfiles.lib). `./start.sh new <name>` writes a new script from its template, and [CLAUDE.md](CLAUDE.md) explains every function.

## Keep it up to date

```bash
git pull
./install.sh          # links again, in case something new came
./start.sh neovim     # any script can run again
```

## When something goes wrong

<details>
<summary><b>"Permission denied" when a script starts</b></summary>

```bash
chmod +x start.sh install.sh
```

</details>

<details>
<summary><b>"command not found" during the installation</b></summary>

`install.sh` needs bash, zsh, tmux and vim. Install the base tools first:

```bash
./start.sh env
```

</details>

<details>
<summary><b>Git does not know who you are</b></summary>

Run `./start.sh git`, or write `~/.config/git/config` yourself:

```ini
[user]
    name = Your Name
    email = your.email@example.com
```

</details>

<details>
<summary><b>Icons in the terminal look broken</b></summary>

Install the fonts and restart the terminal. On Linux, `fc-cache -fv` refreshes the font cache.

```bash
./start.sh font
```

</details>

<details>
<summary><b>The scripts refuse to run as root</b></summary>

Run them as your own user, without `sudo`. They ask for your password when a step needs it.

</details>

<details>
<summary><b>Remove the settings again</b></summary>

This finds the links that point here, so that you can delete the ones you do not want. The installed programs stay.

```bash
find ~ ~/.config -maxdepth 1 -type l -ls | grep dotfiles
```

</details>

Still stuck? [Open an issue](https://github.com/1995parham/dotfiles/issues). Pull requests are welcome too.

## License

[GPL-2.0](LICENSE). The illustration in the banner was made with an image model.
