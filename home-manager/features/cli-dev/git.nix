{ config, lib, pkgs, ... }:
{
    config = lib.mkIf config.features.cli-dev.enable {
        programs.git = {
            enable = true;
            lfs.enable = true;
            settings = {
                user.name = "Georgii Krikun";
                user.email = "georgii.krikun@gmail.com";
                credential.helper = "cache --timeout=86400";
                # The empty helper clears inherited helpers for these hosts, then gh
                # answers. `just login` fills gh's credential store from github_token.
                credential."https://github.com".helper = [
                    ""
                    "${pkgs.gh}/bin/gh auth git-credential"
                ];
                credential."https://gist.github.com".helper = [
                    ""
                    "${pkgs.gh}/bin/gh auth git-credential"
                ];
            };
        };
    };
}
