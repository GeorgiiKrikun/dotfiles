{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features.apps.enable {
        home.packages = [ pkgs.zoom-us ];
    };
}
