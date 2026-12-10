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
                # checkout, fetch, pull, push, reset, restore, and switch then
                # pass --recurse-submodules. Push uses on-demand, so a needed
                # submodule commit is pushed before the parent.
                submodule.recurse = true;
                # clone does not honor submodule.recurse. Clear the alias for
                # the real invocation so this does not call itself.
                alias.clone = "!git -c alias.clone= clone --recurse-submodules";
            };
        };
    };
}
