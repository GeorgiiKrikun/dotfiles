let
    profiles = {
        celantur = import ./celantur.nix;
        home = import ./home.nix;
    };

    hostnameProfiles = builtins.foldl' (acc: name:
        acc // builtins.listToAttrs (map (hostname: {
            name = hostname;
            value = name;
        }) profiles.${name}.hostnames)
    ) { } (builtins.attrNames profiles);
in
{
    inherit profiles hostnameProfiles;
}
