# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Nix-based personal system configuration for a Linux (NixOS) workstation running
the Hyprland Wayland desktop, plus a home-manager layer that also works on macOS
and inside containers. It manages:

- the NixOS system (`nixos/`)
- the per-user environment via home-manager (`home-manager/`)
- application configs consumed as out-of-store symlinks (`configs/`)
- an encrypted secrets store built on sops/age (`secrets/`)
- a Raspberry Pi 5 NixOS image (`nixos-rapsberry/`)

There is **no** `install.sh` / imperative bootstrap. Everything is applied with
Nix flakes, driven by `just` recipes.

## Layout

| Path | What it is |
|---|---|
| `nixos/` | NixOS system flake — `nixosConfigurations.nixos` (`configuration.nix`; disks/bootloader from `/etc/nixos/hardware-configuration.nix`, impure) |
| `home-manager/` | home-manager flake — `profiles/` list features, `features/` define programs and settings |
| `configs/` | App configs symlinked into `~/.config` by home-manager (kitty, hypr, noctalia, nvim, zsh) |
| `secrets/` | Standalone sops/age secrets tooling; encrypted data in the `store/` submodule |
| `nixos-rapsberry/` | Raspberry Pi 5 NixOS config (`nixosConfigurations.rpi5`, aarch64) |
| `tests/container/` | NixOS container image and `just all` runner for a fresh `just switch-term` |
| `utils/`, `wallpapers/` | Helper scripts and assets |

Images are tracked via git-lfs (`.gitattributes`). `secrets/store` is a git
submodule pointing at a **private** repo.

## Applying configuration

Each area has a `justfile`; run `just --list` in it to see recipes.

**System (NixOS):**
```bash
cd nixos && just switch      # sudo nixos-rebuild switch --impure --flake .#nixos
```

**User environment (home-manager):**
```bash
cd home-manager && just switch          # hostname -> profile, then .#<profile>-full_env (Linux) or -darwin
cd home-manager && just switch home     # skip hostname detection
cd home-manager && just switch-term celantur  # .#<profile>-term_only_env
cd home-manager && just install-dotfiles # removes conflicting ~/.zshrc & ~/.config/nvim first, then switches
```

**Updating:** `flake.lock` pins exact commits, so nothing moves until the lock
is updated. `just update` in `nixos/` or `home-manager/` moves every input to
its branch head; `just update-tools` in `home-manager/` moves only
`nixpkgs-unstable` (claude-code, cursor-cli). Switch afterwards.

**Cleaning:** `just gc` deletes old generations and collects garbage. In
`home-manager/` it deletes your home-manager and nix profile generations older
than 14 days (`just gc 3` for 3 days). In `nixos/` it keeps the last 3 system
generations (`just gc 5` for 5), then rewrites the GRUB menu. `just roots` in
`home-manager/` lists leftover GC roots such as `result` links. `just optimise`
in `nixos/` hard-links identical store files.

Each profile in `profiles/` has two feature lists, `environments.term` and `environments.full`. `just switch` activates the full list. `just switch-term` activates the term list. A feature module in `features/` owns the programs and settings for that name; the environment outputs only turn those features on. `celantur` hostnames include `georgii-laptop`. `home` hostnames are unset. The full list adds `graphical-login-session` and `apps`. `celantur` also enables `cursor`. `home` also enables `claude` and `games`. NixOS Steam follows `games` on the full list. An unknown hostname does not switch.

home-manager flake outputs, per profile: `<profile>-full_env` and `<profile>-term_only_env` (`x86_64-linux`), plus `<profile>-full_env-darwin` (`aarch64-darwin`).

**Raspberry Pi:** build/deploy `nixosConfigurations.rpi5` from `nixos-rapsberry/`
(aarch64; the workstation enables `boot.binfmt.emulatedSystems = [ "aarch64-linux" ]`
so it can build Pi closures under QEMU).

## home-manager structure

- `profiles/` — one file per profile. `environments.term` and `environments.full` are lists of feature names. Hostnames select the profile.
- `features/` — one module per feature. Each module declares `features.<name>.enable` and, when enabled, the programs and settings for that feature. A directory under `features/` is one feature: its `default.nix` declares the enable flag and imports the files in that directory. `cli-dev/` is shell, git, dev tools (including the Rust toolchain from rust-overlay, with `rust-src` and `rust-analyzer`), Bitwarden CLI, Neovim, and the GitHub placeholder. Its `commands.nix` holds small alias-like commands put on PATH as scripts, such as `fdate` (a timestamp safe for file and directory names). `graphical-login-session/` is the account, desktop config, session agents, SSH client, and default applications. The desktop shell is Noctalia (bar, dock, launcher, notifications, wallpaper, lock screen), configured in `configs/noctalia/` with a local bar plugin in `configs/noctalia/plugins/`; its theme templates write `configs/hypr/noctalia.lua` and `configs/kitty/themes/`, which are git-ignored. The login screen is Noctalia Greeter on greetd (`nixos/configuration.nix`); Noctalia syncs its wallpaper, palette, and font to it (`shell.greeter_sync`). `apps/` is Spotify, Zoom, and Telegram. `games/` is Lutris, Discord, and NixOS Steam. Standalone files remain their own features: `base`, `cursor` (celantur), and `claude` (home).

Configs are linked with `config.lib.file.mkOutOfStoreSymlink` so edits under
`configs/` take effect live without a rebuild. zsh and nvim are wired up through
home-manager — there is no per-config `setup.sh`/`justfile` to run.

## Neovim config

Based on [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim) with
lazy.nvim. Entry point `configs/nvim/nvim-conf/init.lua`; symlinked to
`~/.config/nvim` by home-manager (`features/cli-dev/nvim.nix`).

Plugins split across `lua/config/plugins/`:
- `core.lua` — general editing plugins
- `lsp.lua` — LSP + completion
- `debug.lua` — DAP (nvim-dap + vscode-cpptools)
- `git.lua` — git integration
- `copilot.lua` — GitHub Copilot
- `ui.lua`, `themes.lua` — UI

Profile detection in `init.lua` switches on hostname (`georgii-laptop` = work
profile). Machine-local overrides go in `lua/config`/`local_config.lua`.

## Secrets (sops/age)

Portable, versioned secrets committed **encrypted-at-rest**. The public
machinery lives here; encrypted data lives in the private `secrets/store`
submodule. Root of trust is a personal age key (`~/.config/sops/age/keys.txt`,
backed up in Bitwarden — never committed). SSH private keys are themselves stored
inside sops. Not wired through sops-nix: the store lives outside the
home-manager flake, and decrypted values must not enter the Nix store.
`just switch` in home-manager runs `secrets/just login`, which decrypts at
switch time and signs in `gh`, Cursor CLI, and Claude Code when those secrets
exist. `github_token` is also written as a Nix access token, which the
home-manager-managed `~/.config/nix/nix.conf` includes.

```bash
cd secrets
just edit          # edit & re-encrypt store/secrets.yaml
just view          # decrypt to stdout
just rekey         # re-encrypt to current .sops.yaml recipients
just login         # sign in tools from the store (also run by home-manager switch)
just deploy-ssh    # materialize a stored SSH key onto a new machine
```

See `secrets/README.md` for the full trust model and first-time setup. Only
**public** age keys belong in `.sops.yaml`.

## Conventions

- Nix files use 4-space indentation.
- Flakes pin `nixpkgs` to `nixos-26.11` (the Pi too); home-manager uses
  `release-26.11`. claude-code and cursor-cli come from `nixos-unstable`
  through an overlay in `home-manager/flake.nix`.
- `nixpkgs.config.allowUnfree = true` is set in both system and home layers.
- Ongoing ideas / TODOs live in `todo.md` and `long-plan-todo.md`.
