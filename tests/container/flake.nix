{
    description = "NixOS container image for home-manager switch and login tests";

    inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

    outputs = { self, nixpkgs }: {
        nixosConfigurations.container = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            modules = [ ./image.nix ];
        };

        packages.x86_64-linux.default =
            self.nixosConfigurations.container.config.system.build.tarball;
    };
}
