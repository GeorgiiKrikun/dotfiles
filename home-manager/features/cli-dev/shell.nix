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

        # `use flake` in a project's .envrc loads its dev shell on cd and
        # keeps it as a GC root in .direnv/, so `just gc` doesn't delete it.
        programs.direnv = {
            enable = true;
            nix-direnv.enable = true;
        };
    };
}
