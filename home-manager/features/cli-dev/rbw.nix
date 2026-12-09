{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features.cli-dev.enable {
        programs.rbw = {
            enable = true;
            settings = {
                email = "georgii.krikun@gmail.com";
                pinentry = pkgs.pinentry-curses;
                lock_timeout = 3600;
            };
        };
    };
}
