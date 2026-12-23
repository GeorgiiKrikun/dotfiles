{ config, lib, pkgs, ... }:
let
    dotfiles = "${config.home.homeDirectory}/software/dotfiles";
in
{
    config = lib.mkIf config.features."graphical-login-session".enable {
        home.packages = with pkgs; [
            nerd-fonts.commit-mono
            inter # Noctalia's shell font
        ];
        # Builds the font cache on switch, so new fonts above show up at once.
        fonts.fontconfig.enable = true;

        # Bar, launcher, notifications, wallpaper, and lock screen. No `settings`:
        # the config is the out-of-store link below, so edits apply live.
        programs.noctalia.enable = pkgs.stdenv.hostPlatform.isLinux;

        home.file = {
            ".config/kitty".source = config.lib.file.mkOutOfStoreSymlink
                "${dotfiles}/configs/kitty";
        } // lib.optionalAttrs (!pkgs.stdenv.hostPlatform.isDarwin) {
            ".vscode/extensions/ms-vscode.cpptools/extension".source =
                "${pkgs.vscode-extensions.ms-vscode.cpptools}/share/vscode/extensions/ms-vscode.cpptools";
            ".config/hypr".source = config.lib.file.mkOutOfStoreSymlink
                "${dotfiles}/configs/hypr";
            ".config/waybar".source = config.lib.file.mkOutOfStoreSymlink
                "${dotfiles}/configs/waybar";
            ".config/mako".source = config.lib.file.mkOutOfStoreSymlink
                "${dotfiles}/configs/mako";
            ".config/noctalia".source = config.lib.file.mkOutOfStoreSymlink
                "${dotfiles}/configs/noctalia";
        };

        programs.zsh.oh-my-zsh.plugins = [ "kitty" ];

        programs.zsh.initContent = ''
            if (( $+commands[xhost] )); then
                xhost +local:docker
            fi
        '';
    };
}
