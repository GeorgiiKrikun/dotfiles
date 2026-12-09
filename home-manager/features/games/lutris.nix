{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features.games.enable {
        home.packages = lib.optionals (!pkgs.stdenv.isDarwin) [
            pkgs.lutris
        ];
    };
}
