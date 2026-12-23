{ config, lib, pkgs, ... }:
let
    pythonWithDebugpy = pkgs.python3.withPackages (ps: [ ps.debugpy ]);
in
{
    config = lib.mkIf config.features.cli-dev.enable {
        home.file.".local/bin/python-debugpy".source = "${pythonWithDebugpy}/bin/python3";

        home.packages = (with pkgs; [
            ripgrep
            bottom
            fd
            git
            zip
            unzip
            lazygit
            nodejs
            just
            nixd
            uv
            jq
            tree-sitter
            ouch
            gh
            (rust-bin.stable.latest.default.override {
                extensions = [ "rust-src" "rust-analyzer" ];
            })
        ]) ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.cudaPackages.nsight_systems ];
    };
}
