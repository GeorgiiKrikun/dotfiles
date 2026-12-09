{ config, lib, pkgs, ... }:
{
    options.features.cursor.enable = lib.mkEnableOption "Cursor CLI";

    config = lib.mkIf config.features.cursor.enable {
        home.packages = [ pkgs.cursor-cli ];
    };
}
