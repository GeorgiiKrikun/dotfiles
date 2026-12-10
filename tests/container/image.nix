# A real NixOS system packaged as a container rootfs.
# System tools live in the system profile. The tester user profile starts empty,
# which is what Home Manager expects.
{ pkgs, modulesPath, ... }:
{
    imports = [ "${modulesPath}/virtualisation/docker-image.nix" ];

    documentation.enable = false;
    system.stateVersion = "26.05";

    nix.settings = {
        experimental-features = [ "nix-command" "flakes" ];
        trusted-users = [ "root" "tester" ];
    };

    # resolvconf replaces the resolver Docker injects with an empty file.
    # Leave it off so the container keeps the host nameserver. The static
    # list is the fallback when nothing else writes resolv.conf.
    networking.firewall.enable = false;
    networking.resolvconf.enable = false;
    networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];

    environment.systemPackages = with pkgs; [
        git
        just
        bashInteractive
    ];

    # docker exec starts a non-login shell whose PATH is /usr/bin:/bin.
    # NixOS keeps ls, bash, git, and just in the system profile, so link them
    # onto that default PATH.
    system.activationScripts.linkContainerBins = ''
        mkdir -p /usr/bin /bin
        for bin in /run/current-system/sw/bin/*; do
            ln -sfn "$bin" "/usr/bin/''${bin##*/}"
        done
        ln -sfn /run/current-system/sw/bin/bash /bin/bash
    '';

    users.users.tester = {
        isNormalUser = true;
        extraGroups = [ "wheel" "tty" ];
        createHome = true;
    };
    security.sudo.wheelNeedsPassword = false;
}
