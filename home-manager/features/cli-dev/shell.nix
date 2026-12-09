{ config, lib, ... }:
{
    config = lib.mkIf config.features.cli-dev.enable {
        programs.zsh = {
            enable = true;
            oh-my-zsh = {
                enable = true;
                theme = "robbyrussell";
                plugins = [ "git" "aws" "docker" "docker-compose" "extract" "pip" "rust" "z" ];
            };
            initContent = lib.mkMerge [
                (lib.mkBefore ''
                    ZSH_DISABLE_COMPFIX=true
                '')
                ''
                    export USER_ID=$(id -u)
                    export GROUP_ID=$(id -g)
                ''
            ];
            sessionVariables = {
                EDITOR = "nvim";
            };
        };
    };
}
