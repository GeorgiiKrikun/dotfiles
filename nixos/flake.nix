{
    description = "NixOS system configuration";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
        profiles = {
            url = "path:../home-manager/profiles";
            flake = false;
        };
    };

    outputs = { self, nixpkgs, profiles }:
    {
        # Impure: configuration.nix imports /etc/nixos/hardware-configuration.nix
        # and reads /etc/hostname to choose a profile.
        nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = {
                dotfilesProfiles = import profiles;
            };
            modules = [ ./configuration.nix ];
        };
    };
}
