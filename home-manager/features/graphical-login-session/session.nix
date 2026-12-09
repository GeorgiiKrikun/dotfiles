{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features."graphical-login-session".enable {
        systemd.user.services.gnome-keyring-secrets = {
            Unit = {
                Description = "GNOME Keyring secrets component";
                WantedBy = [ "graphical-session.target" ];
                After = [ "graphical-session.target" ];
            };
            Service = {
                Type = "simple";
                ExecStart = "${pkgs.gnome-keyring}/bin/gnome-keyring-daemon --start --foreground --components=secrets";
                Restart = "on-failure";
            };
        };

        systemd.user.services.polkit-gnome-authentication-agent-1 = {
            Unit = {
                Description = "polkit-gnome-authentication-agent-1";
                WantedBy = [ "graphical-session.target" ];
                After = [ "graphical-session.target" ];
            };
            Service = {
                Type = "simple";
                ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
                Restart = "on-failure";
                RestartSec = 1;
                TimeoutStopSec = 10;
            };
        };
    };
}
