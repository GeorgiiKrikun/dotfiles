{ config, lib, ... }:
{
    config = lib.mkIf config.features."graphical-login-session".enable {
        services.ssh-agent.enable = true;

        home.activation.sshConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            if [ ! -e "$HOME/.ssh/config" ]; then
                run mkdir -p "$HOME/.ssh"
                run chmod 700 "$HOME/.ssh"
                run install -m600 ${../../default-ssh-config} "$HOME/.ssh/config"
            fi
        '';
    };
}
