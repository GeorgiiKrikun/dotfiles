{ config, lib, pkgs, ... }:
{
    options.features.cursor.enable = lib.mkEnableOption "Cursor CLI";

    config = lib.mkIf config.features.cursor.enable {
        # `secrets/just login` stores a CLI session from this key. The wrapper
        # passes the same key on later runs so a browser login is not required.
        home.packages = [
            (pkgs.writeShellScriptBin "cursor-agent" ''
                secret="''${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles-secrets/cursor_api_key"
                if [ -z "''${CURSOR_API_KEY:-}" ] && [ -r "$secret" ]; then
                    CURSOR_API_KEY=$(cat "$secret")
                    export CURSOR_API_KEY
                fi
                exec ${pkgs.cursor-cli}/bin/cursor-agent "$@"
            '')
        ];
    };
}
