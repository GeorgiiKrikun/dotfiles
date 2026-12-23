# Portable NixOS config. Disks, bootloader, hostname, and GPU wiring live in
# the installer-generated /etc/nixos/hardware-configuration.nix (not in git).
# Rebuilds must be impure: `just switch`.

{ config, lib, pkgs, dotfilesProfiles, ... }:
let
    host = lib.removeSuffix "\n" (builtins.readFile /etc/hostname);
    profileName = dotfilesProfiles.hostnameProfiles.${host} or null;
    enabledFeatures =
        if profileName == null then [ ]
        else dotfilesProfiles.profiles.${profileName}.environments.full;
in
{
    imports = [ /etc/nixos/hardware-configuration.nix ];

    # Use latest kernel.
    boot.kernelPackages = pkgs.linuxPackages_latest;
    boot.kernelParams = [
        "quiet"
        "rd.systemd.show_status=false"
        "rd.udev.log_level=3"
        "udev.log_level=3"
        # Intel laptop eDP: PSR often blanks the panel under Wayland while the TTY/login still works.
        "i915.enable_psr=0"
    ];
    boot.consoleLogLevel = 0;

    # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.++

    # Configure network proxy if necessary
    # networking.proxy.default = "http://user:password@proxy:port/";
    # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

    # Enable networking
    networking.networkmanager.enable = true;

    # Set your time zone.
    time.timeZone = "Europe/Vienna";

    # Select internationalisation properties.
    i18n.defaultLocale = "en_US.UTF-8";

    i18n.extraLocaleSettings = {
        LC_ADDRESS = "de_AT.UTF-8";
        LC_IDENTIFICATION = "de_AT.UTF-8";
        LC_MEASUREMENT = "de_AT.UTF-8";
        LC_MONETARY = "de_AT.UTF-8";
        LC_NAME = "de_AT.UTF-8";
        LC_NUMERIC = "de_AT.UTF-8";
        LC_PAPER = "de_AT.UTF-8";
        LC_TELEPHONE = "de_AT.UTF-8";
        LC_TIME = "de_AT.UTF-8";
    };

    # Keyboard layout (used by XWayland and virtual console)
    services.xserver.xkb = {
        layout = "us";
        variant = "";
    };

    # Hyprland Wayland compositor
    programs.hyprland = {
        enable = true;
        xwayland.enable = true;
    };
    environment.pathsToLink = [ "/share/hypr" ];

    # Login screen: Noctalia Greeter on greetd, styled like the Noctalia shell.
    # Noctalia copies its wallpaper, palette, font and monitor layout here
    # (Sync, shell.greeter_sync in configs/noctalia). A switch never restarts
    # greetd, so changes show at the next boot.
    services.displayManager.noctalia-greeter = {
        enable = true;
        # Lets Noctalia's Sync run without an admin password (appearance only).
        passwordlessSyncUsers = [ "georgii" ];
        settings = {
            user.default = "georgii"; # opens at the password field
            session.default = "Hyprland";
        };
    };
    # The greeter runs as its own user and can't see fonts from home-manager.
    fonts.packages = [ pkgs.inter ];
    # Keep greetd's own output off the console the greeter draws on.
    systemd.services.greetd.serviceConfig = {
        StandardOutput = "null";
        StandardError = "journal";
    };

    security.polkit.enable = true;

    services.gnome.gnome-keyring.enable = true;
    security.pam.services.greetd.enableGnomeKeyring = true;

    # XDG portals (needed for screen sharing, file pickers, etc.)
    xdg.portal = {
        enable = true;
        extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    };

    # Enable CUPS to print documents.
    services.printing.enable = true;

    # Enable sound with pipewire.
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
    };

    users.users.georgii = {
        isNormalUser = true;
        description = "georgii";
        extraGroups = [
            "networkmanager"
            "wheel"
            "docker"
        ];
        packages = with pkgs; [
            gparted
        ];
        shell = pkgs.zsh;
    };

    virtualisation.docker = {
        enable = true;
        # Registers the nvidia runtime so Compose `driver: nvidia` / `--gpus` work.
        # Deprecated (NixOS prefers CDI), but this is what the cpp-processing
        # compose files still request.
        enableNvidia = true;
    };

    hardware.nvidia-container-toolkit.enable = true;

    # Install firefox.
    programs.firefox.enable = true;
    # File manager. It also serves org.freedesktop.FileManager1 on D-Bus, which
    # "Show in folder" uses (Noctalia screenshots, browser downloads). The
    # session bus only finds services installed here, not from home-manager.
    programs.thunar.enable = true;
    services.gvfs.enable = true;    # trash, USB drives, network shares
    services.tumbler.enable = true; # thumbnails, e.g. for screenshots
    programs.zsh.enable = true;
    programs.nix-ld.enable = true;
    programs.nix-ld.libraries = with pkgs; [
        stdenv.cc.cc
    ];

    nixpkgs.config.allowUnfree = true;

    # List packages installed in system profile. To search, run:
    # $ nix search wget
    environment.systemPackages = with pkgs; [
        kitty
        git
        git-lfs
        just
        gcc
        gnumake
        awscli2
        time
        # Wayland / Hyprland ecosystem. Bar, launcher, notifications, wallpaper
        # and screenshots come from Noctalia (home-manager).
        wl-clipboard
        brightnessctl
        pamixer
        pavucontrol
        networkmanagerapplet
        polkit_gnome
        libreoffice
        typst
        playerctl
        # Document / media viewers
        zathura
        imv
        mpv
        google-chrome
        python3
        ffmpeg
    ];

    system.stateVersion = "25.11";

    services.blueman.enable = true;
    # Battery state for Noctalia's battery widget (the laptop).
    services.upower.enable = true;
    # Follows the home-manager "games" feature for this machine's profile.
    programs.steam = {
        enable = lib.elem "games" enabledFeatures;
        remotePlay.openFirewall = true;
    };

    hardware.graphics.enable = true;
    hardware.graphics.enable32Bit = true;
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
        modesetting.enable = true;
        powerManagement.enable = lib.mkDefault false;
        open = true;
        package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
    hardware.bluetooth.enable = true;
    hardware.bluetooth.powerOnBoot = true;  # powers up on boot

    # Allow your user to use binary caches
    nix.settings.trusted-users = [ "georgii" ];

    # Enable flakes system-wide (sudo nixos-rebuild runs as root and never
    # reads ~/.config/nix/nix.conf)
    nix.settings.experimental-features = [ "nix-command" "flakes" ];

    # Allow building aarch64 packages via QEMU emulation
    boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

    # Swap: compressed RAM swap (zram) as the fast first tier, plus an
    # on-disk swap file as overflow. zram gets a higher priority than the
    # swap file by default, so it fills first and the file only catches the
    # rest. The file also serves as a real capacity backstop under heavy load.
    zramSwap = {
        enable = true;
        memoryPercent = 50;   # up to 50% of RAM used for compressed swap
    };
    swapDevices = [
        { device = "/swapfile"; size = 8 * 1024; }  # 8 GiB, size is in MiB
    ];
}
