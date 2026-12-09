let
    common = import ./common.nix;
in
{
    hostnames = [ "georgii-laptop" ];
    environments = {
        term = common.term ++ [ "cursor" ];
        full = common.term ++ [ "cursor" ] ++ common.workstation;
    };
}
