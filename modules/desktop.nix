# The system half of the desktop: session, login screen, audio, packages and
# the settings file the shell reads.
{ config, lib, pkgs, ... }:

let
  cfg = config.sukashi;
  home = config.users.users.${cfg.user}.home;

  # What the shell and the scripts have to know (shell/services/Settings.qml)
  settings = {
    inherit (cfg) weather player;
    glassRegions = true; # The matching renderer reserves the extended arrival mark.
    keyboard = config.services.xserver.xkb.layout;
    ai = cfg.ai.enable;
    passwords = cfg.chrome.enable;
    apps = lib.sort (a: b: a.workspace < b.workspace) (lib.mapAttrsToList
      (key: a: { inherit key; inherit (a) label workspace icon class command; })
      (lib.filterAttrs (_: a: a.enable) cfg.apps));
  };
in
{
  config = lib.mkIf cfg.enable {
    system.nixos = {
      distroName = lib.mkDefault "Sukashi";
      distroId = lib.mkDefault "sukashi";
      extraOSReleaseArgs = {
        LOGO = lib.mkDefault "sukashi";
        HOME_URL = lib.mkDefault "https://github.com/joshua-heidrich/isola";
      };
    };
    environment.etc."sukashi/settings.json".text = builtins.toJSON settings;
    # Older checkouts and scripts read this path.
    environment.etc."isola/settings.json".text = builtins.toJSON settings;

    # The button that updates the system works on a flake (scripts/system-update.py)
    nix.settings.experimental-features = [ "nix-command" "flakes" ];

    # ---- Sessions ----
    # Hyprland is managed by uwsm: it runs as wayland-wm@Hyprland.service,
    # graphical-session.target comes up properly and the parts of the desktop
    # are systemd user units (home.nix)
    programs.hyprland = { enable = true; withUWSM = true; };
    services.displayManager.defaultSession = lib.mkDefault "hyprland-uwsm";
    services.quickshellGreeter = { enable = lib.mkDefault true; lookOf = cfg.user; monitorMode = cfg.monitorMode; };

    # GNOME brings the settings, the accounts and the file manager; as a
    # session it is the way out when Hyprland does not start
    services.desktopManager.gnome.enable = lib.mkIf cfg.gnomeSession (lib.mkDefault true);
    services.gnome = {
      gnome-online-accounts.enable = true;   # calendar
      gnome-keyring.enable = true;
    };
    services.gvfs.enable = true;
    environment.gnome.excludePackages = with pkgs; [ yelp gnome-user-docs gnome-tour ];

    # Fallback lock screen, and the PAM service the shell's lock screen
    # authenticates against (scripts/lock-screen.sh, shell/lock.qml)
    programs.hyprlock.enable = true;
    # Bound to Hyprland: under GNOME it finds no idle protocol. The caffeine
    # switch stops and starts it.
    services.hypridle.enable = true;
    systemd.user.services.hypridle = {
      unitConfig.ConditionEnvironment = "XDG_CURRENT_DESKTOP=Hyprland";
      serviceConfig.RestartSec = 2;
      # Its own PATH has not even bash: the lock script did not start, and
      # the session stayed open after ten minutes and through sleep
      path = lib.mkForce [ "/run/current-system/sw" ];
    };

    # ---- Hardware ----
    networking.networkmanager.enable = lib.mkDefault true;
    hardware.bluetooth.enable = lib.mkDefault true;
    security.rtkit.enable = lib.mkDefault true;
    security.polkit.enable = true;
    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
    };
    # A rebuild must not restart the sound server under running programs: some
    # never reconnect. The new version takes over at the next login.
    systemd.user.services.pipewire.restartIfChanged = false;
    systemd.user.services.pipewire-pulse.restartIfChanged = false;
    systemd.user.services.wireplumber.restartIfChanged = false;

    # ---- Terminal ----
    programs.fish = {                  # what the terminal starts
      enable = true;
      interactiveShellInit = "set -g fish_greeting";
    };
    programs.starship.enable = lib.mkDefault true;
    # What starts programs that belong into one (launcher, file manager) asks this
    xdg.terminal-exec = {
      enable = lib.mkDefault true;
      settings.default = lib.mkDefault (lib.unique [ "${cfg.terminal.program}.desktop" "kitty.desktop" ]);
    };

    # An overlay, not an override in the package list: this way the installed
    # Chrome is pkgs.google-chrome, which the search for security fixes needs
    # to replace it
    nixpkgs.overlays = lib.mkIf cfg.chrome.enable [
      (_: prev: {
        google-chrome = prev.google-chrome.override { commandLineArgs = lib.concatStringsSep " " cfg.chrome.flags; };
      })
    ];

    # ---- Packages ----
    fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono (pkgs.callPackage ./glass-font.nix { }) ];
    programs.firefox.enable = lib.mkIf (cfg.apps.browser.enable && cfg.apps.browser.command == "firefox") true;
    environment.systemPackages = with pkgs; [
      (runCommand "sukashi-icons" { } ''
        install -Dm644 ${../assets/logo.svg} $out/share/icons/hicolor/scalable/apps/sukashi.svg
        install -Dm644 ${../assets/logo-mono.svg} $out/share/icons/hicolor/scalable/apps/sukashi-symbolic.svg
      '')
      quickshell               # the shell
      kitty
      nautilus
      gnome-control-center     # accounts, printers and the rest of the settings
      bibata-cursors
      papirus-icon-theme
      fastfetch
      # Look
      awww                     # wallpaper
      matugen                  # palette from the wallpaper
      imagemagick
      ffmpeg-headless          # stills and previews of live wallpapers
      hyprsunset               # night light
      # Tools behind the binds and the islands
      libnotify
      grim
      slurp
      wf-recorder
      hyprpicker
      wl-clipboard
      cliphist
      socat
      playerctl
      vulnix                   # security scan
      (writeShellScriptBin "cve-db" ''
        exec ${python3.withPackages (ps: [ (ps.toPythonModule vulnix) ])}/bin/python3 ${../scripts/cve-db.py}
      '')
      git                      # the update commits the lock file
      (python3.withPackages (ps: lib.optional cfg.chrome.enable ps.cryptography))
    ]
    ++ lib.optional (cfg.terminal.package != null) cfg.terminal.package
    ++ lib.optionals cfg.chrome.enable [
      google-chrome
      libsecret                # Chrome's key for the passwords island
    ]
    ++ lib.optionals cfg.ai.enable cfg.ai.packages;

    # Chrome watches its policy directory, and theme-gtk.sh writes the color of
    # the wallpaper there on every change
    environment.etc."opt/chrome/policies/managed" = lib.mkIf cfg.chrome.enable {
      source = "${home}/.local/state/theme/chrome-policies";
    };

    home-manager = {
      useGlobalPkgs = lib.mkDefault true;
      useUserPackages = lib.mkDefault true;
      backupFileExtension = lib.mkDefault "before-sukashi";
      extraSpecialArgs.sukashi = cfg // {
        inherit settings;
        keyboard = { inherit (config.services.xserver.xkb) layout variant; };
      };
      users.${cfg.user} = import ./home.nix;
    };
  };
}
