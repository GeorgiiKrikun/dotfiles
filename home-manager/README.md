# home-manager

## Usage

From this directory:

```bash
just switch                 # full desktop for this machine's hostname
just switch celantur       # full desktop, profile chosen explicitly
just switch home
just switch-term celantur   # CLI only; profile is required
just switch-term home
just install-dotfiles       # remove conflicting ~/.zshrc and ~/.config/nvim, then switch
```

`just switch` with no argument reads `hostname -s` and looks it up in `profiles/`. An unknown hostname stops. It does not fall through to `home`.

`just switch` and `just switch-term` then run `just login` in `../secrets`. That signs in `gh` and, on a machine with no saved session, Cursor CLI and Claude Code, from the private secrets store. A missing age key or store skips login and does not fail the switch. See `secrets/README.md`.

`georgii-laptop` selects `celantur`. The `home` profile has no hostnames yet, so select it by name.

## Profiles

A profile is a hostname list plus two feature lists.

| Profile | Term | Full |
|---|---|---|
| `celantur` | `base`, `cli-dev`, `cursor` | term plus `graphical-login-session`, `apps` |
| `home` | `base`, `cli-dev`, `claude` | term plus `graphical-login-session`, `apps`, `games` |

`profiles/common.nix` holds the lists shared by both profiles. `full` is `term` plus the workstation features.

## Features

A name in those lists turns on `features.<name>.enable`. A directory under `features/` is one feature: `default.nix` declares the flag and imports the files in that directory.

| Feature | What it adds |
|---|---|
| `base` | home-manager. Username and home come from `HM_USERNAME` and `HM_HOME`, or from the user running the switch. The uid is that user's uid. |
| `cli-dev` | zsh, git, Neovim, Bitwarden CLI, dev tools |
| `cursor` | Cursor CLI, work only |
| `claude` | Claude Code, home only |
| `graphical-login-session` | user `georgii`, desktop config, session agents, SSH client, default apps |
| `apps` | Spotify, Zoom, Telegram |
| `games` | Lutris and Discord. NixOS Steam follows this feature on the full list |
