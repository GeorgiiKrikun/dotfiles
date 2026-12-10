#!/bin/sh
# Runs inside the NixOS container as tester.
set -eu

profile=${1:-celantur}
export PATH="${HOME}/.nix-profile/bin:/run/current-system/sw/bin:${PATH:-/usr/bin:/bin}"
export USER="${USER:-tester}"
export HOME="${HOME:-/home/tester}"
export LOGNAME="$USER"

i=0
while [ ! -S /nix/var/nix/daemon-socket/socket ]; do
    i=$((i + 1))
    if [ "$i" -gt 60 ]; then
        echo "test: nix daemon did not start" >&2
        exit 1
    fi
    sleep 1
done

cd "$HOME/dotfiles/home-manager"
echo "test: user=$(id) home=$HOME profile=$profile"
start=$(date +%s)
just switch-term "$profile"
echo "test: switch-term took $(( $(date +%s) - start ))s"
echo "test: gh=$(command -v gh)"
echo "test: cursor-agent=$(command -v cursor-agent)"
echo "test: git=$(command -v git)"
gh auth status || echo "test: gh is not logged in"
cursor-agent status || echo "test: cursor-agent is not logged in"
echo "test: done"
