{ lib, ... }:
{
    imports = [
        ./account.nix
        ./desktop.nix
        ./session.nix
        ./ssh.nix
        ./mime.nix
    ];

    options.features."graphical-login-session".enable = lib.mkEnableOption "graphical login session";
}
