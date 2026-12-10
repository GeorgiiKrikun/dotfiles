{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features.cli-dev.enable {
        programs.rbw = {
            enable = true;
            settings = {
                email = "georgii.krikun@gmail.com";
                # pinentry-curses is a full-screen dialog. Pasting a key into it
                # keeps the trailing newline, so Bitwarden rejects the value.
                # pinentry-tty is a single line on the terminal and takes a
                # normal paste.
                pinentry = pkgs.pinentry-tty;
                lock_timeout = 3600;
            };
        };
    };
}
