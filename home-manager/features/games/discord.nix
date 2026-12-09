{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features.games.enable {
        home.packages = [ pkgs.discord ];
    };
}
