let
    common = import ./common.nix;
in
{
    hostnames = [ ];
    environments = {
        term = common.term ++ [ "claude" ];
        full = common.term ++ [ "claude" ] ++ common.workstation ++ [ "games" ];
    };
}
