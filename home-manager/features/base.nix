{ config, lib, pkgs, ... }:
{
    options.features.base.enable = lib.mkEnableOption "home-manager baseline";

    # These read the process environment, so `just switch` evaluates impurely.
    # HM_USERNAME and HM_HOME win. Otherwise the user running the switch is used,
    # including a container user with an arbitrary name, uid, and home.
    # graphical-login-session replaces both with the workstation account.
    config = lib.mkIf config.features.base.enable {
        home.username = lib.mkDefault (
            let
                chosen = builtins.getEnv "HM_USERNAME";
                current = builtins.getEnv "USER";
            in
            if chosen != "" then chosen else if current != "" then current else "appuser"
        );
        home.homeDirectory = lib.mkDefault (
            let
                chosen = builtins.getEnv "HM_HOME";
                current = builtins.getEnv "HOME";
            in
            if chosen != "" then chosen else if current != "" then current else "/home/${config.home.username}"
        );
        home.stateVersion = lib.mkDefault "24.11";
        programs.home-manager.enable = true;

        # ~/.config/nix/nix.conf. nix.package only validates the generated file
        # at build time; it is not installed. `secrets/just login` writes the
        # included file from github_token, so Nix fetches from GitHub with a
        # token. `!include` skips it when it is missing or unreadable.
        nix.package = pkgs.nix;
        nix.settings.experimental-features = [ "nix-command" "flakes" ];
        nix.extraOptions = ''
            !include ${config.xdg.configHome}/dotfiles-secrets/nix_access_tokens.conf
        '';
    };
}
