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

    users.users.tester = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        createHome = true;
    };
    security.sudo.wheelNeedsPassword = false;
}
