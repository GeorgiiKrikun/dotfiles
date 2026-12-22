# Secrets

A portable, versioned secrets store built on [sops](https://github.com/getsops/sops)
and [age](https://github.com/FiloSottile/age). Secrets are committed
**encrypted-at-rest** and can be carried between machines — including SSH private
keys.

`cd home-manager && just switch` (and `just switch-term`) finish by running
`just login` in this directory. Login decrypts the store with the age key and
signs in the tools below. Decrypted values stay out of the Nix store. If the
age key or `store/secrets.yaml` is missing, login is skipped and the switch
still succeeds.

## Layout

```
secrets/
  flake.nix     devshell: sops, age, ssh-to-age, rbw, python3
  .sops.yaml    recipient rules — PUBLIC age keys only (safe to commit)
  justfile      workflow recipes
  login.py      apply store/secrets.yaml to gh, Nix, Cursor CLI, Claude Code, ssh
  store/        git submodule -> PRIVATE repo; holds encrypted secrets.yaml
```

### Why the public/private split

sops encrypts **values**, not keys. In an encrypted file the secret *names* and
structure (`example_token:`, `ssh_ed25519_private:`, …) stay in cleartext. This
outer `secrets/` dir lives in the public dotfiles repo (reusable machinery,
public age keys only). The encrypted data itself lives in a **separate private
repo** mounted at `store/`, so that metadata — and the blast radius of any
accidental plaintext slip — stays private.

## The trust model (read this once)

- The **root identity is a personal age key**. Its public half is a recipient in
  `.sops.yaml`; its private half lives at `~/.config/sops/age/keys.txt` and is
  backed up in **Bitwarden**, never committed.
- **SSH private keys are stored *inside* sops** as ordinary secrets.
- These two facts must not collapse into a loop: the thing that *unlocks* sops
  (the age key) is never one of the secrets stored *inside* sops. So a fresh
  machine bootstraps from Bitwarden (one step), then can decrypt everything —
  including its SSH keys.

## First-time setup (once, ever)

```bash
# 1. Generate your personal age key
age-keygen -o ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt

# 2. Put its PUBLIC key (the `age1…` "public key:" line) into .sops.yaml,
#    replacing the age1REPLACE… placeholder.

# 3. Back up the PRIVATE key to Bitwarden so new machines can bootstrap
cd secrets
just store-key        # paste the AGE-SECRET-KEY-… line
```

## Everyday use

```bash
cd secrets
just edit             # edit store/secrets.yaml (opens $EDITOR, re-encrypts on save)
just view             # decrypt store/secrets.yaml to stdout
just login            # sign in tools from the store (also run at the end of home-manager switch)
```

## New machine

```bash
git submodule update --init secrets/store   # pull the private store
cd secrets
just bootstrap                              # restore age key from Bitwarden
just view                                   # confirm you can decrypt
just deploy-ssh                             # optional: drop the stored SSH key into ~/.ssh
```

## Adding another recipient (e.g. a machine's own key)

```bash
cd secrets
just add-machine ~/.ssh/id_ed25519   # prints an age1… key
# add that key under `age:` in .sops.yaml
just rekey                           # re-encrypt all secrets to the new recipient set
```

`ssh-to-age` derives an age key from an ed25519 SSH key, so a machine can decrypt
using a key it already has — no new secret to distribute. This is optional
convenience on top of the personal-key root.

## Tool login

`just login` reads flat keys from `store/secrets.yaml`. Each key is optional.
The first switch installs `gh` and `cursor-agent` into `~/.nix-profile`, which
the current shell is not using yet. Login looks in that profile on its own.

| Key | What login does |
|---|---|
| `github_token` | `gh auth login --with-token`. A classic PAT. `gh` asks for `repo`, `read:org`, and `gist`; add `write:packages` if you publish packages. An existing `gh` login is left in place, including when the saved token differs. The token is also written to `~/.config/dotfiles-secrets/nix_access_tokens.conf`, which the home-manager `nix.conf` includes, so Nix fetches `github:` flakes with it (higher API rate limit, private inputs). |
| `cursor_api_key` | A Cursor dashboard key whose type is Cursor and whose permissions include the CLI. `just login` exchanges it for a stored CLI session. No browser prompt. |
| `claude_code_oauth_token` | Written the same way. Generate it once with `claude setup-token` (about a year). The `claude` wrapper exports it only when `~/.claude/.credentials.json` is missing. |
| `ssh_ed25519_private` | Installed to `~/.ssh/id_ed25519` when that file is absent. `just deploy-ssh` still overwrites a chosen path on purpose. |

Git uses `gh` as the credential helper for `https://github.com` and `https://gist.github.com`, so HTTPS remotes work once `gh` is logged in.

These stay interactive. Login cannot finish them:

- `rbw` (the master password is the thing that bootstraps the age key)
- Spotify, Zoom, Telegram, Discord
- Claude Code when `~/.claude/.credentials.json` already exists

Open a new terminal after the first switch that installs the wrappers. The
current shell may still be pointing at the previous `cursor-agent` or `claude`.
