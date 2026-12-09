{ config, lib, ... }:
{
    options.features.base.enable = lib.mkEnableOption "home-manager baseline";

    # Containers do not know the user at build time. The graphical-login-session
    # feature overrides these defaults with the real identity.
    config = lib.mkIf config.features.base.enable {
        home.username = lib.mkDefault (let u = builtins.getEnv "HM_USERNAME"; in if u != "" then u else "appuser");
        home.homeDirectory = lib.mkDefault (let h = builtins.getEnv "HM_HOME"; in if h != "" then h else "/home/appuser");
        home.stateVersion = lib.mkDefault "24.11";
        programs.home-manager.enable = true;
    };
}
