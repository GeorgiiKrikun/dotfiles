{ lib, ... }:
{
    imports = [
        ./spotify.nix
        ./zoom.nix
        ./telegram.nix
    ];

    options.features.apps.enable = lib.mkEnableOption "Spotify, Zoom, and Telegram";
}
