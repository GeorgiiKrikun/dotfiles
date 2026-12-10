{ config, lib, pkgs, ... }:
{
    options.features.claude.enable = lib.mkEnableOption "Claude Code";

    config = lib.mkIf config.features.claude.enable {
        # The wrapper passes the stored token only when this machine has no
        # saved login. `secrets/just login` writes the token file.
        home.packages = [
            (pkgs.writeShellScriptBin "claude" ''
                secret="''${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles-secrets/claude_code_oauth_token"
                session="$HOME/.claude/.credentials.json"
                if [ -z "''${CLAUDE_CODE_OAUTH_TOKEN:-}" ] && [ ! -s "$session" ] && [ -r "$secret" ]; then
                    CLAUDE_CODE_OAUTH_TOKEN=$(cat "$secret")
                    export CLAUDE_CODE_OAUTH_TOKEN
                fi
                exec ${pkgs.claude-code}/bin/claude "$@"
            '')
        ];
    };
}
