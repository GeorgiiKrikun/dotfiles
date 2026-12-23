{ config, lib, pkgs, ... }:
let
    dotfiles = "${config.home.homeDirectory}/software/dotfiles";
in
{
    config = lib.mkIf config.features."graphical-login-session".enable {
        home.packages = with pkgs; [
            nerd-fonts.commit-mono
        ];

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
        };

        programs.zsh.oh-my-zsh.plugins = [ "kitty" ];

        programs.zsh.initContent = ''
            if (( $+commands[xhost] )); then
                xhost +local:docker
            fi
        '';
    };
}
