{
    description = "My core system dependencies";

    inputs = {
        nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
        nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
        home-manager = {
            url = "github:nix-community/home-manager";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        rust-overlay = {
            url = "github:oxalica/rust-overlay";
            inputs.nixpkgs.follows = "nixpkgs";
        };
    };

    outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, rust-overlay }:
        let
            lib = nixpkgs.lib;

            profiles = (import ./profiles).profiles;

            # Packages pulled from nixos-unstable while 26.05 lags behind.
            # claude-code needs >= 2.1.280 for Opus 5.5; cursor-cli for freshness.
            unstableOverlay = system: final: prev:
                let
                    unstable = import nixpkgs-unstable {
                        system = system;
                        config.allowUnfree = true;
                    };
                in {
                    inherit (unstable) claude-code cursor-cli;
                }
                # 26.05's nsight_systems (2025.1) deletes bin/nsys and bin/nsys-ui.
                // lib.optionalAttrs (lib.hasSuffix "-linux" system) {
                    nsight_systems = unstable.cudaPackages.nsight_systems;
                };

            mkPkgs = system:
                import nixpkgs {
                    system = system;
                    config.allowUnfree = true;
                    overlays = [ (unstableOverlay system) rust-overlay.overlays.default ];
                };

            mkHomeConfig = { system, profile, environment }:
                let
                    selected = profiles.${profile}.environments.${environment};
                in
                    home-manager.lib.homeManagerConfiguration {
                        pkgs = mkPkgs system;
                        modules = [
                            ./features
                            { features = lib.genAttrs selected (_: { enable = true; }); }
                        ];
                    };

            homeConfigurations = lib.listToAttrs (lib.concatMap (profile: [
                {
                    name = "${profile}-full_env";
                    value = mkHomeConfig {
                        system = "x86_64-linux";
                        inherit profile;
                        environment = "full";
                    };
                }
                {
                    name = "${profile}-term_only_env";
                    value = mkHomeConfig {
                        system = "x86_64-linux";
                        inherit profile;
                        environment = "term";
                    };
                }
                {
                    name = "${profile}-full_env-darwin";
                    value = mkHomeConfig {
                        system = "aarch64-darwin";
                        inherit profile;
                        environment = "full";
                    };
                }
            ]) (lib.attrNames profiles));
        in
        {
            inherit homeConfigurations;
        };
}
