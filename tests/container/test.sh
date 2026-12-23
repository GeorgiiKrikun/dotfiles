#!/usr/bin/env bash
# Build a NixOS container, boot it, and run a home-manager switch as tester.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../.." && pwd)
image=dotfiles-nixos-test
name=dotfiles-nixos-test
profile=${PROFILE:-celantur}
age_key=${SOPS_AGE_KEY_FILE:-${HOME:-}/.config/sops/age/keys.txt}

build() {
    nix build --accept-flake-config --out-link "$here/result" "$here"
}

load() {
    local tarball
    tarball=$(echo "$here"/result/tarball/*.tar.xz)
    docker import \
        --change 'ENV PATH=/run/current-system/sw/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin' \
        --change 'CMD ["/init"]' \
        "$tarball" "$image"
}

# docker exec does not source /etc/profile, so its PATH never sees the Nix store.
link_bins() {
    docker exec "$name" /run/current-system/sw/bin/sh -c '
        PATH=/run/current-system/sw/bin
        mkdir -p /usr/bin /bin
        for bin in /run/current-system/sw/bin/*; do
            ln -sfn "$bin" "/usr/bin/${bin##*/}"
        done
        ln -sfn /run/current-system/sw/bin/bash /bin/bash
    '
}

up() {
    docker rm -f "$name" >/dev/null 2>&1 || true
    # Never --privileged: that hands systemd the host's VTs, GPU, input, and a
    # writable /sys, and a boot with it logged out the desktop session.
    # SYS_ADMIN only lets activation mount /run and the image remount its own
    # cgroup. Docker's device allowlist still keeps host devices out.
    docker run -d --name "$name" \
        --cap-add SYS_ADMIN \
        --cgroupns=private \
        -e container=docker \
        "$image" /init
    local i
    for i in $(seq 1 90); do
        if docker exec "$name" /run/current-system/sw/bin/true >/dev/null 2>&1; then
            link_bins
            return 0
        fi
        sleep 1
    done
    echo "container did not finish booting" >&2
    docker logs "$name" >&2 || true
    exit 1
}

copy_repo() {
    docker exec "$name" /run/current-system/sw/bin/mkdir -p /home/tester/dotfiles
    tar -C "$repo" \
        --exclude result \
        --exclude .direnv \
        --exclude tests/container/result \
        -cf - . \
        | docker exec -i "$name" /run/current-system/sw/bin/tar -C /home/tester/dotfiles -xf -
    if [[ -f "$age_key" ]]; then
        docker exec "$name" /run/current-system/sw/bin/install -d -m 700 -o tester -g users \
            /home/tester/.config/sops/age
        docker cp "$age_key" "$name":/home/tester/.config/sops/age/keys.txt
        docker exec "$name" /run/current-system/sw/bin/chown tester:users \
            /home/tester/.config/sops/age/keys.txt
        docker exec "$name" /run/current-system/sw/bin/chmod 600 \
            /home/tester/.config/sops/age/keys.txt
    else
        echo "test: no age key at $age_key; login will skip" >&2
    fi
    docker exec "$name" /run/current-system/sw/bin/chown -R tester:users /home/tester
}

fix_dns() {
    docker exec "$name" /run/current-system/sw/bin/sh -c '
        PATH=/run/current-system/sw/bin
        if ! grep -q "^nameserver" /etc/resolv.conf 2>/dev/null; then
            printf "nameserver 127.0.0.11\nnameserver 1.1.1.1\nnameserver 8.8.8.8\n" > /etc/resolv.conf
        fi
    '
}

run_test() {
    link_bins
    fix_dns
    docker cp "$here/inside.sh" "$name":/home/tester/inside.sh
    docker exec "$name" /run/current-system/sw/bin/chown -R tester:users /home/tester
    docker exec "$name" /run/current-system/sw/bin/chmod 755 /home/tester/inside.sh
    docker exec -u tester -e USER=tester -e HOME=/home/tester -e LOGNAME=tester \
        "$name" /home/tester/inside.sh "$profile"
}

down() {
    docker rm -f "$name" >/dev/null 2>&1 || true
}

cmd=${1:-all}
case "$cmd" in
    build) build ;;
    load) load ;;
    up) up ;;
    copy) copy_repo ;;
    test) run_test ;;
    down) down ;;
    all)
        build
        load
        up
        copy_repo
        run_test
        ;;
    *)
        echo "usage: $0 [build|load|up|copy|test|down|all]" >&2
        exit 2
        ;;
esac
