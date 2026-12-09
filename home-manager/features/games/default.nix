{ lib, ... }:
{
    imports = [
        ./lutris.nix
        ./discord.nix
    ];

    options.features.games.enable = lib.mkEnableOption "Lutris and Discord";
}
