{ config, lib, ... }:
{
    config = lib.mkIf config.features.cli-dev.enable {
        programs.git = {
            enable = true;
            lfs.enable = true;
            settings = {
                user.name = "Georgii Krikun";
                user.email = "georgii.krikun@gmail.com";
                credential.helper = "cache --timeout=86400";
            };
        };
    };
}
