{ config, lib, pkgs, ... }:
let
    # Small commands on PATH, one per entry: name = script body.
    # Unlike zsh aliases they also work in scripts, $(...), other shells, and editors.
    commands = {
        # 2026-12-26_14-30-05: no spaces or colons, so it is safe as a file or
        # directory name everywhere, and names sort by time. Extra arguments go
        # to date: `fdate -u`, `fdate -d yesterday`, `fdate -r file`.
        fdate = ''exec ${pkgs.coreutils}/bin/date +%Y-%m-%d_%H-%M-%S "$@"'';
    };
in
{
    config = lib.mkIf config.features.cli-dev.enable {
        home.packages = lib.mapAttrsToList pkgs.writeShellScriptBin commands;
    };
}
