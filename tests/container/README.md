# Container test

A NixOS system image for trying `just switch-term` and the secrets login on a
fresh machine. It is NixOS: system tools are in the system profile, and the
`tester` user profile starts empty. Home Manager can install into that profile.

The `nixos/nix` image on Docker Hub is not this. It is a single-user toolbox
with packages already installed in root's profile, and its `/etc/passwd` is a
symlink into the Nix store.

## What is included

| File | Role |
|---|---|
| `flake.nix`, `image.nix` | NixOS configuration whose output is a rootfs tarball |
| `test.sh` | Build, import, boot, copy this repo, run the switch |
| `inside.sh` | The commands that run as `tester` |
| `justfile` | The same steps as separate recipes |

`git` and `just` are installed on the system profile. The image does not contain
the dotfiles checkout or the age key. `test.sh` copies the checkout in at run
time. If `~/.config/sops/age/keys.txt` exists on the host, it is copied into
the tester home for that run only. It is not part of the image.

## Run

From this directory, with Docker available:

```bash
just all
```

`PROFILE=home just test` repeats the switch against another profile without
rebuilding. `just down` removes the container.

The container name and image name are both `dotfiles-nixos-test`. Boot does
not use `--privileged`. That would give the container's systemd the host's
`/dev` (VTs, GPU, input) and a writable `/sys`, and one such boot logged out
the desktop session. `test.sh` adds only `SYS_ADMIN`, so activation can mount
`/run` and the image can remount its own cgroup read-write for systemd.
`container=docker` tells systemd it is a guest. Docker's device allowlist
still blocks host devices. Nix builds in the image run without the sandbox,
which cannot mount `/proc` under Docker's masked paths.

```bash
docker exec -it dotfiles-nixos-test bash
```

`ls`, `bash`, `git`, and `just` are linked into `/usr/bin`, because `docker exec` does not source `/etc/profile` and would otherwise miss the NixOS profile. A shell as `tester` is `docker exec -u tester -it dotfiles-nixos-test bash`.

NixOS resolvconf would replace Docker's resolver with an empty file, so the
image leaves resolvconf off and the container keeps the host nameserver.
`test.sh` writes public resolvers if a running container still has none.

## What the test checks

`inside.sh` runs `just switch-term celantur` (or `PROFILE`) as `tester`, then
prints whether `gh`, `cursor-agent`, and `git` are on `PATH`. The switch recipe
also runs `secrets/just login`. Login signs in `gh` and Cursor when the age key
and `secrets/store` were copied in. Without them it prints a skip line and the
switch still succeeds.

Home Manager installs those tools into `~/.nix-profile`. The shell that just
ran the switch does not have that directory on `PATH` yet, so login searches
the profile itself, and `inside.sh` adds it before the checks.

A login failure, such as a rejected token, fails the test. A skipped login does
not.

## Later automation

`test.sh all` is the command to run from CI. The build is the slow step. The
switch downloads the home-manager closure into the container's empty store, so
that time is the setup cost of a new machine. Login time is the `just login`
part of the same recipe.
