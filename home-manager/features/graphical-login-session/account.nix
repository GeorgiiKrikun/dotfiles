{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features."graphical-login-session".enable {
        home.username = "georgii";
        home.homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/georgii" else "/home/georgii";
    };
}
