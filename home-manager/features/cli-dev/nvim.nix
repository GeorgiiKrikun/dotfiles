{ config, lib, pkgs, ... }:
let
    dotfiles = "${config.home.homeDirectory}/software/dotfiles";
in
{
    config = lib.mkIf config.features.cli-dev.enable {
        home.packages = [ pkgs.neovim ];

        home.file.".config/nvim".source = config.lib.file.mkOutOfStoreSymlink
            "${dotfiles}/configs/nvim/nvim-conf";
    };
}
