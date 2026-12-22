#!/usr/bin/env python3
"""Sign CLIs in from the sops store. Run by `just login` after `just switch`.

Every key in store/secrets.yaml is optional. Missing keys are skipped.
Values are never printed.

  github_token              classic PAT, passed to `gh auth login --with-token`
                            and written as a Nix access token for github.com.
  cursor_api_key            Cursor dashboard API key. Exchanged for a stored
                            CLI session, with no browser login.
  claude_code_oauth_token   token printed by `claude setup-token`. The claude
                            wrapper reads it only when there is no saved login.
  ssh_ed25519_private       installed to ~/.ssh/id_ed25519 when that file is
                            absent. An existing key is left alone.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
STORE = ROOT / "store" / "secrets.yaml"


def log(message: str) -> None:
    print(f"secrets: {message}", file=sys.stderr)


def config_home() -> Path:
    override = os.environ.get("XDG_CONFIG_HOME")
    if override:
        return Path(override)
    return Path.home() / ".config"


def secrets_dir() -> Path:
    path = config_home() / "dotfiles-secrets"
    path.mkdir(parents=True, exist_ok=True)
    os.chmod(path, 0o700)
    return path


def age_key_path() -> Path:
    override = os.environ.get("SOPS_AGE_KEY_FILE")
    if override:
        return Path(override)
    return Path.home() / ".config" / "sops" / "age" / "keys.txt"


def profile_bins() -> list[Path]:
    """Profiles a first `just switch` has not put on PATH yet."""
    home = Path.home()
    user = os.environ.get("USER") or home.name
    return [
        home / ".nix-profile" / "bin",
        Path(f"/etc/profiles/per-user/{user}/bin"),
    ]


def command(name: str) -> str | None:
    found = shutil.which(name)
    if found:
        return found
    for directory in profile_bins():
        path = directory / name
        if path.is_file() and os.access(path, os.X_OK):
            return str(path)
    return None


def with_profile_path(env: dict[str, str]) -> dict[str, str]:
    prefix = os.pathsep.join(str(path) for path in profile_bins() if path.is_dir())
    if prefix:
        env["PATH"] = prefix + os.pathsep + env.get("PATH", "")
    return env


def redact(text: str, secrets: list[str]) -> str:
    redacted = text
    for secret in secrets:
        if secret:
            redacted = redacted.replace(secret, "***")
    return redacted


def optional_str(data: dict, key: str) -> str | None:
    value = data.get(key)
    if value is None or value == "":
        return None
    if not isinstance(value, str):
        raise SystemExit(f"secrets: {key} must be a string")
    stripped = value.strip()
    if not stripped:
        return None
    return stripped


def atomic_write(path: Path, text: str, mode: int) -> bool:
    """Write text if it differs. Return True when the file changed."""
    if path.is_symlink():
        raise SystemExit(f"secrets: refusing to write through symlink {path}")
    payload = text.encode()
    if path.is_file() and path.read_bytes() == payload:
        os.chmod(path, mode)
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(f".{path.name}.tmp")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, mode)
    try:
        os.write(fd, payload)
    finally:
        os.close(fd)
    os.chmod(tmp, mode)
    os.replace(tmp, path)
    os.chmod(path, mode)
    return True


def login_cursor(key: str, errors: list[str]) -> None:
    install_secret_file("cursor_api_key", key)
    agent = command("cursor-agent")
    if agent is None:
        log("cursor-agent is not installed; saved the key only")
        return
    env = with_profile_path(os.environ.copy())
    env["CURSOR_API_KEY"] = key
    env["NO_OPEN_BROWSER"] = "1"
    env.pop("CURSOR_AUTH_TOKEN", None)
    try:
        proc = subprocess.run(
            [agent, "--list-models"],
            capture_output=True,
            env=env,
            timeout=90,
        )
    except subprocess.TimeoutExpired:
        errors.append("cursor-agent login timed out")
        log("cursor-agent login timed out")
        return
    detail = redact(
        (proc.stdout + proc.stderr).decode(errors="replace"),
        [key],
    )
    if proc.returncode != 0 or "API key is invalid" in detail or "Authentication required" in detail:
        errors.append("cursor-agent login failed")
        log("cursor-agent login failed")
        tail = "\n".join(line for line in detail.strip().splitlines()[-15:])
        if tail:
            print(tail, file=sys.stderr)
        return
    log("cursor-agent logged in")


def install_secret_file(name: str, value: str) -> None:
    path = secrets_dir() / name
    changed = atomic_write(path, value + "\n", 0o600)
    log(f"{'updated' if changed else 'unchanged'} {path}")


def install_nix_access_token(token: str) -> None:
    """The home-manager nix.conf pulls this file in with `!include`."""
    install_secret_file("nix_access_tokens.conf", f"access-tokens = github.com={token}")


def gh_env() -> dict[str, str]:
    env = with_profile_path(os.environ.copy())
    env.pop("GH_TOKEN", None)
    env.pop("GITHUB_TOKEN", None)
    env["GH_PROMPT_DISABLED"] = "1"
    return env


def login_github(token: str, errors: list[str]) -> None:
    gh = command("gh")
    if gh is None:
        log("gh is not installed; skipped github_token")
        return
    env = gh_env()
    status = subprocess.run(
        [gh, "auth", "status", "--hostname", "github.com"],
        capture_output=True,
        text=True,
        env=env,
    )
    if status.returncode == 0:
        current = subprocess.run(
            [gh, "auth", "token", "--hostname", "github.com"],
            capture_output=True,
            text=True,
            env=env,
        )
        if current.returncode != 0:
            log("gh is already logged in; left the saved token in place")
            return
        if current.stdout.strip() == token:
            log("gh already logged in")
            return
        account = re.search(r"account (\S+)", status.stdout + status.stderr)
        who = account.group(1) if account else "<you>"
        log(
            "gh is logged in with a different token; left it in place. "
            f"To replace it: gh auth logout --hostname github.com --user {who} && just login"
        )
        return

    proc = subprocess.run(
        [
            gh,
            "auth",
            "login",
            "--hostname",
            "github.com",
            "--git-protocol",
            "ssh",
            "--skip-ssh-key",
            "--with-token",
        ],
        input=(token + "\n").encode(),
        capture_output=True,
        env=env,
    )
    if proc.returncode != 0:
        detail = redact(proc.stderr.decode(errors="replace"), [token]).strip()
        errors.append("gh auth login failed")
        log("gh auth login failed" + (f": {detail}" if detail else ""))
        return
    log("gh logged in")


def install_ssh_key(private_key: str, errors: list[str]) -> None:
    ssh_dir = Path.home() / ".ssh"
    ssh_dir.mkdir(parents=True, exist_ok=True)
    os.chmod(ssh_dir, 0o700)
    dest = ssh_dir / "id_ed25519"
    if dest.is_symlink():
        errors.append("~/.ssh/id_ed25519 is a symlink")
        log("refusing to replace symlink ~/.ssh/id_ed25519")
        return
    if dest.exists():
        log("ssh key already present; left ~/.ssh/id_ed25519 in place")
        return
    atomic_write(dest, private_key + "\n", 0o600)
    log("wrote ~/.ssh/id_ed25519")

    pub = ssh_dir / "id_ed25519.pub"
    if pub.exists() or pub.is_symlink() or shutil.which("ssh-keygen") is None:
        return
    derived = subprocess.run(
        ["ssh-keygen", "-y", "-f", str(dest)],
        capture_output=True,
    )
    if derived.returncode != 0 or not derived.stdout.strip():
        log("could not derive ~/.ssh/id_ed25519.pub; the private key is installed")
        return
    atomic_write(pub, derived.stdout.decode().strip() + "\n", 0o644)
    log("wrote ~/.ssh/id_ed25519.pub")


def decrypt_store() -> dict:
    key = age_key_path()
    if not key.is_file():
        log(f"no age key at {key}; skipping tool login")
        raise SystemExit(0)
    if not STORE.is_file():
        log(
            "store/secrets.yaml is not checked out; skipping tool login "
            "(git submodule update --init secrets/store)"
        )
        raise SystemExit(0)
    env = os.environ.copy()
    env["SOPS_AGE_KEY_FILE"] = str(key)
    proc = subprocess.run(
        ["sops", "-d", "--output-type", "json", str(STORE)],
        capture_output=True,
        env=env,
    )
    if proc.returncode != 0:
        sys.stderr.buffer.write(proc.stderr)
        raise SystemExit(1)
    data = json.loads(proc.stdout)
    if not isinstance(data, dict):
        raise SystemExit("secrets: store/secrets.yaml is not a mapping")
    return data


def apply_secrets(data: dict) -> int:
    errors: list[str] = []
    token = optional_str(data, "github_token")
    if token is not None:
        login_github(token, errors)
        install_nix_access_token(token)
    cursor = optional_str(data, "cursor_api_key")
    if cursor is not None:
        login_cursor(cursor, errors)
    claude = optional_str(data, "claude_code_oauth_token")
    if claude is not None:
        install_secret_file("claude_code_oauth_token", claude)
    private_key = optional_str(data, "ssh_ed25519_private")
    if private_key is not None:
        install_ssh_key(private_key, errors)
    if not any((token, cursor, claude, private_key)):
        log("no tool secrets in the store")
    return 1 if errors else 0


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--json",
        type=Path,
        help="read a decrypted JSON document instead of calling sops",
    )
    args = parser.parse_args()
    if args.json:
        data = json.loads(args.json.read_text())
        if not isinstance(data, dict):
            raise SystemExit("secrets: JSON document is not a mapping")
    else:
        data = decrypt_store()
    raise SystemExit(apply_secrets(data))


if __name__ == "__main__":
    main()
