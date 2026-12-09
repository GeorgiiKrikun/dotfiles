{ config, lib, ... }:
{
    # GitHub login settings land here. The cli-dev feature already includes the gh package.
    config = lib.mkIf config.features.cli-dev.enable { };
}
