{ lib, ... }:
{
    imports = [
        ./shell.nix
        ./git.nix
        ./dev.nix
        ./rbw.nix
        ./nvim.nix
        ./gh.nix
    ];

    options.features.cli-dev.enable = lib.mkEnableOption "shell, git, editor, and development CLI tools";
}
