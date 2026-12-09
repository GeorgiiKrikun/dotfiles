{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features.apps.enable {
        home.packages = [ pkgs.telegram-desktop ];

        xdg.mimeApps.defaultApplications = {
            "x-scheme-handler/tg" = "org.telegram.desktop.desktop";
            "x-scheme-handler/tonsite" = "org.telegram.desktop.desktop";
        };
    };
}
