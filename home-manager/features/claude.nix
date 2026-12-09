{ config, lib, pkgs, ... }:
{
    options.features.claude.enable = lib.mkEnableOption "Claude Code";

    config = lib.mkIf config.features.claude.enable {
        home.packages = [ pkgs.claude-code ];
    };
}
