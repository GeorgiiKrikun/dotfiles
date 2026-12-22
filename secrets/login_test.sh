#!/usr/bin/env bash
# Exercise login.py against a fake store. No real tokens, no sops.
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

export HOME="$tmp/home"
export XDG_CONFIG_HOME="$tmp/config"
export PATH="$tmp/bin:$PATH"
export STUB_DIR="$tmp/stubs"
unset GH_TOKEN GITHUB_TOKEN SOPS_AGE_KEY_FILE || true
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$tmp/bin" "$tmp/stubs"

TOKEN='ghp_testtokenvalue'
CURSOR='cursor_test_api_key'
CLAUDE='sk-ant-oat01-testtoken'
SSH_KEY='-----BEGIN OPENSSH PRIVATE KEY-----
dGVzdC1rZXk=
-----END OPENSSH PRIVATE KEY-----'
export SSH_KEY

python3 - "$tmp/secrets.json" <<'PY'
import json, os, sys
doc = {
    "github_token": "ghp_testtokenvalue",
    "cursor_api_key": "cursor_test_api_key",
    "claude_code_oauth_token": "sk-ant-oat01-testtoken",
    "ssh_ed25519_private": os.environ["SSH_KEY"],
}
with open(sys.argv[1], "w") as fh:
    json.dump(doc, fh)
PY

cat > "$tmp/bin/gh" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$STUB_DIR/args"
case "$1:$2" in
    auth:status)
        if [ "${STUB_LOGGED_IN:-}" = 1 ]; then
            echo "Logged in to github.com account TestUser (keyring)"
            exit 0
        fi
        echo "You are not logged into any GitHub hosts" >&2
        exit 1
        ;;
    auth:token)
        printf '%s' "$STUB_TOKEN"
        exit 0
        ;;
    auth:login)
        cat > "$STUB_DIR/login-stdin"
        exit 0
        ;;
    *)
        echo "unexpected gh $*" >&2
        exit 9
        ;;
esac
EOF
chmod +x "$tmp/bin/gh"

export STUB_CURSOR_KEY="$CURSOR"
cat > "$tmp/bin/cursor-agent" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$STUB_DIR/cursor-args"
if [ "$CURSOR_API_KEY" = "$STUB_CURSOR_KEY" ]; then
    echo match >> "$STUB_DIR/cursor-key"
else
    echo mismatch >> "$STUB_DIR/cursor-key"
fi
if [ -n "$NO_OPEN_BROWSER" ]; then
    echo no-browser >> "$STUB_DIR/cursor-key"
fi
exit 0
EOF
chmod +x "$tmp/bin/cursor-agent"

assert_mode() {
    local path=$1 mode=$2 actual
    actual=$(stat -c %a "$path")
    if [ "$actual" != "$mode" ]; then
        echo "expected $path mode $mode, got $actual" >&2
        exit 1
    fi
}

assert_no_secrets() {
    local out=$1 secret
    for secret in "$TOKEN" "$CURSOR" "$CLAUDE" "$SSH_KEY"; do
        if printf '%s' "$out" | grep -F -q -- "$secret"; then
            echo "login output contained a secret" >&2
            exit 1
        fi
    done
}

out=$(python3 "$root/login.py" --json "$tmp/secrets.json" 2>&1)
printf '%s\n' "$out"
assert_no_secrets "$out"
grep -F -q "gh logged in" <<<"$out"
grep -F -q "updated $XDG_CONFIG_HOME/dotfiles-secrets/cursor_api_key" <<<"$out"
grep -F -q "cursor-agent logged in" <<<"$out"
grep -F -q -- "--list-models" "$tmp/stubs/cursor-args"
grep -F -q match "$tmp/stubs/cursor-key"
grep -F -q no-browser "$tmp/stubs/cursor-key"
grep -F -q "updated $XDG_CONFIG_HOME/dotfiles-secrets/claude_code_oauth_token" <<<"$out"
grep -F -q "updated $XDG_CONFIG_HOME/dotfiles-secrets/nix_access_tokens.conf" <<<"$out"
grep -F -q "wrote ~/.ssh/id_ed25519" <<<"$out"
printf '%s\n' "$TOKEN" | cmp - "$tmp/stubs/login-stdin"
printf 'access-tokens = github.com=%s\n' "$TOKEN" | cmp - "$XDG_CONFIG_HOME/dotfiles-secrets/nix_access_tokens.conf"
printf '%s\n' "$CURSOR" | cmp - "$XDG_CONFIG_HOME/dotfiles-secrets/cursor_api_key"
printf '%s\n' "$CLAUDE" | cmp - "$XDG_CONFIG_HOME/dotfiles-secrets/claude_code_oauth_token"
assert_mode "$XDG_CONFIG_HOME/dotfiles-secrets" 700
assert_mode "$XDG_CONFIG_HOME/dotfiles-secrets/cursor_api_key" 600
assert_mode "$XDG_CONFIG_HOME/dotfiles-secrets/claude_code_oauth_token" 600
assert_mode "$XDG_CONFIG_HOME/dotfiles-secrets/nix_access_tokens.conf" 600
assert_mode "$HOME/.ssh" 700
assert_mode "$HOME/.ssh/id_ed25519" 600
if [ -e "$HOME/.ssh/id_ed25519.pub" ]; then
    echo "did not expect a public key from the fixture" >&2
    exit 1
fi

# Same saved token: do not call login again, and do not replace an existing ssh key.
export STUB_LOGGED_IN=1
export STUB_TOKEN="$TOKEN"
rm -f "$tmp/stubs/args" "$tmp/stubs/login-stdin"
printf 'keep-me\n' > "$HOME/.ssh/id_ed25519"
chmod 600 "$HOME/.ssh/id_ed25519"
out=$(python3 "$root/login.py" --json "$tmp/secrets.json" 2>&1)
printf '%s\n' "$out"
assert_no_secrets "$out"
grep -F -q "gh already logged in" <<<"$out"
grep -F -q "unchanged $XDG_CONFIG_HOME/dotfiles-secrets/cursor_api_key" <<<"$out"
grep -F -q "unchanged $XDG_CONFIG_HOME/dotfiles-secrets/nix_access_tokens.conf" <<<"$out"
grep -F -q "ssh key already present" <<<"$out"
if [ -e "$tmp/stubs/login-stdin" ]; then
    echo "gh auth login ran even though the saved token matched" >&2
    exit 1
fi
printf 'keep-me\n' | cmp - "$HOME/.ssh/id_ed25519"

# A different saved token is left in place.
export STUB_TOKEN='ghp_different'
rm -f "$tmp/stubs/args" "$tmp/stubs/login-stdin"
out=$(python3 "$root/login.py" --json "$tmp/secrets.json" 2>&1)
printf '%s\n' "$out"
assert_no_secrets "$out"
grep -F -q "different token" <<<"$out"
grep -F -q "gh auth logout --hostname github.com --user TestUser" <<<"$out"
if [ -e "$tmp/stubs/login-stdin" ]; then
    echo "gh auth login ran for a different existing token" >&2
    exit 1
fi

# A symlink must not be followed.
ln -sfn "$tmp/elsewhere" "$XDG_CONFIG_HOME/dotfiles-secrets/cursor_api_key"
if python3 "$root/login.py" --json "$tmp/secrets.json" >"$tmp/symlink.out" 2>&1; then
    echo "symlink write was accepted" >&2
    exit 1
fi
grep -F -q "refusing to write through symlink" "$tmp/symlink.out"

echo "login_test: ok"
