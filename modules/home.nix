# The user's half of the desktop: config files, session services and what a
# fresh home needs to look right from the first login on.
{ config, osConfig, lib, pkgs, sukashi, ... }:

let
  # Desktop autostart as systemd user units. uwsm brings up
  # graphical-session.target once Hyprland is ready, and these hang off it:
  # ordered start, restart on crash, logs in the journal, clean shutdown
  # on logout. Bound to Hyprland so the GNOME fallback session does not
  # start them. PATH: units do not inherit the login shell's PATH.
  desktopService =
    { description
    , exec
    , after ? [ ]
    , wants ? [ ]
    , oneshot ? false
    , service ? { }
    , triggers ? [ ]     # restart the unit when one of these changes
    }: {
      Unit = {
        Description = description;
        ConditionEnvironment = "XDG_CURRENT_DESKTOP=Hyprland";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ] ++ after;
        Wants = wants;
      } // lib.optionalAttrs (triggers != [ ]) { X-Restart-Triggers = map toString triggers; };
      Service = {
        Type = if oneshot then "oneshot" else "simple";
        ExecStart = exec;
        Environment = [
          "PATH=%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/wrappers/bin:/run/current-system/sw/bin:/var/lib/flatpak/exports/bin:%h/.local/share/flatpak/exports/bin"
        ];
      } // (if oneshot then { RemainAfterExit = true; } else {
        Restart = "on-failure";
        RestartSec = 1;
      }) // service;
      Install.WantedBy = [ "graphical-session.target" ];
    };

  # From the store, or from a working copy (sukashi.checkout)
  file = path:
    if sukashi.checkout == null then ../. + "/${path}"
    else config.lib.file.mkOutOfStoreSymlink "${sukashi.checkout}/${path}";

  apps = lib.filterAttrs (_: a: a.enable) sukashi.apps;
  sorted = lib.sort (a: b: a.workspace < b.workspace) (lib.mapAttrsToList (id: a: a // { inherit id; }) apps);
  lines = lib.concatStringsSep "\n";
  # The app behind sukashi.player (Settings.playerApp in the shell). The media
  # island starts it and gives it songs, so it opens on its workspace without
  # taking the focus there; its key and its icon in the bar still go to it
  isPlayer = a: sukashi.player != "" && lib.hasInfix (lib.toLower sukashi.player) (lib.toLower a.command);
  # The binds in the shape the shortcut sheet reads (scripts/keybindings-list.py)
  bind = keys: label: action: "bind(${builtins.toJSON keys}, ${builtins.toJSON label}, ${action})";

  webBinds = lib.mapAttrsToList (id: a: bind a.shortcut a.label ''exec(app .. "webapp-${id}.desktop")'')
    (lib.filterAttrs (_: a: a.shortcut != null) sukashi.webApps);

  hyprlandConfig = lib.replaceStrings
    [ "@kbLayout@" "@kbVariant@" "@monitorMode@" "@terminal@" "@appRules@" "@appBinds@" "@shellBinds@" "@extraConfig@" ]
    [
      sukashi.keyboard.layout
      sukashi.keyboard.variant
      sukashi.monitorMode
      sukashi.terminal.program
      (lines (
        lib.optional sukashi.ai.enable
          ''hl.window_rule({ name = "ws-ai", match = { class = "^(org.ai.panel)$" }, workspace = "11 silent" })''
        ++ map (a: ''hl.window_rule({ name = "ws-${a.id}", match = { class = ${builtins.toJSON "^(${a.class})$"} }, workspace = "${toString a.workspace}${lib.optionalString (isPlayer a) " silent"}"${lib.optionalString (isPlayer a) ", focus_on_activate = false"} })'') sorted
      ))
      (lines (
        map (a: bind "SUPER + ${a.key}" "${a.label} workspace" ''script("app-workspace.sh ${a.id}")'')
          (lib.filter (a: a.key != null) sorted)
        ++ lib.optional (webBinds != [ ]) "\nsection(\"Web apps\")"
        ++ webBinds
      ))
      (lines (
        lib.optionals sukashi.ai.enable [
          (bind "SUPER + A" "New AI session" ''script("ai-panel.sh --new")'')
          (bind "SUPER + SHIFT + A" "Resume an AI session" ''script("ai-panel.sh --pick")'')
        ]
        ++ lib.optional sukashi.chrome.enable (bind sukashi.chrome.passwordsKey "Passwords" ''exec("qs ipc call passwords toggle")'')
      ))
      sukashi.hyprland.extraConfig
    ]
    (builtins.readFile ../config/hypr/hyprland.lua);
in
{
  imports = [ ./web-apps.nix ./zen.nix ];

  home.stateVersion = lib.mkDefault osConfig.system.stateVersion;

  # ---------------------------------------------------------------------------
  # Config files
  # ---------------------------------------------------------------------------
  xdg.configFile = {
    "quickshell".source = file "shell";
    # Keep one directory for looks and hooks, including user-installed files.
    "sukashi".source = config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/isola";
    "isola/scripts".source = file "scripts";
    "hypr/surfaces.lua".source = file "config/hypr/surfaces.lua";
    "hypr/session.lua".source = file "config/hypr/session.lua";
    "hypr/crt.frag".source = file "config/hypr/crt.frag";
    "hypr/hypridle.conf".source = file "config/hypr/hypridle.conf";
    "hypr/hyprlock.conf".source = file "config/hypr/hyprlock.conf";
    "kitty/kitty.conf".source = file "config/kitty/kitty.conf";
    "sukashi-terminal/config".source = file "config/isola-terminal/config";
    "isola-terminal/config".source = file "config/isola-terminal/config";
    # What the scripts start (terminal, scripts/lib.sh)
    "isola/terminal".text = "${sukashi.terminal.program}\n";
    "fastfetch/config.jsonc".source = file "config/fastfetch/config.jsonc";
    "fastfetch/sukashi.txt".source = file "config/fastfetch/sukashi.txt";
    "matugen".source = file "config/matugen";
    "xdg-desktop-portal/hyprland-portals.conf".source = file "config/xdg-desktop-portal/hyprland-portals.conf";
  };

  # Only what is missing is written: the wallpapers are the user's to change,
  # and the theme scripts rewrite the color files
  home.activation.sukashiSeed = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    seed() { [ -e "$2" ] || run install -Dm644 "$1" "$2"; }
    if ! [ -e "$HOME/Pictures/wallpapers" ]; then
      for f in ${../wallpapers}/*; do
        name="''${f##*/}"
        seed "$f" "$HOME/Pictures/wallpapers/''${name/#isola/sukashi}"
      done
    fi
    # hyprlock does not start without the file it includes
    seed ${../config/hypr/hyprlock-colors.conf} "$HOME/.local/state/theme/hyprlock-colors.conf"
    if ! [ -e "$HOME/.local/state/quickshell/wallpaper" ]; then
      run mkdir -p "$HOME/.local/state/quickshell"
      wall="$HOME/Pictures/wallpapers/sukashi.jpg"
      if ! [ -e "$wall" ] && [ -e "$HOME/Pictures/wallpapers/isola.jpg" ]; then
        wall="$HOME/Pictures/wallpapers/isola.jpg"
      fi
      run sh -c 'echo "$1" > "$HOME/.local/state/quickshell/wallpaper"' sh "$wall"
    fi
    run mkdir -p "$HOME/.local/state/theme/chrome-policies"
  '';

  # ---------------------------------------------------------------------------
  # Cursor and GTK defaults; theme-gtk.sh keeps scheme, accent and icons in
  # step with the wallpaper from then on
  # ---------------------------------------------------------------------------
  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Ice";
    package = pkgs.bibata-cursors;
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = lib.mkDefault "prefer-dark";
    icon-theme = lib.mkDefault "Papirus-Dark";
  };

  # ---------------------------------------------------------------------------
  # Session services (see desktopService above); hypridle comes from
  # services.hypridle
  # ---------------------------------------------------------------------------
  systemd.user.services = {
    awww-daemon = desktopService {
      description = "awww wallpaper daemon";
      exec = "${pkgs.awww}/bin/awww-daemon --format argb";
    };
    # Last wallpaper + matugen palette (the script waits for the daemon)
    wallpaper-restore = desktopService {
      description = "Restore the last wallpaper and re-apply the theme";
      exec = "%h/.config/isola/scripts/wallpaper-restore.sh";
      after = [ "awww-daemon.service" ];
      wants = [ "awww-daemon.service" ];
      oneshot = true;
    };

    # Plays a live wallpaper above the still one; not running without one
    # (scripts/wallpaper-set.sh). Qt Multimedia is for this instance only.
    live-wallpaper = lib.recursiveUpdate (desktopService {
      description = "Live wallpaper";
      exec = "${pkgs.quickshell}/bin/qs -p %h/.config/quickshell/wallpaper.qml";
      after = [ "awww-daemon.service" "wallpaper-restore.service" ];
      service.Nice = 5;
    }) {
      Unit.ConditionFileNotEmpty = "%h/.local/state/quickshell/wallpaper-live";
      Service.Environment = [
        "PATH=/run/current-system/sw/bin"
        "NIXPKGS_QT6_QML_IMPORT_PATH=${pkgs.qt6.qtmultimedia}/lib/qt-6/qml"
        "QT_PLUGIN_PATH=${pkgs.qt6.qtmultimedia}/lib/qt-6/plugins"
      ];
    };

    # Bar, islands, launcher, power menu, and the session's polkit agent
    # (password prompts, modules/auth/AuthPrompt.qml). KillMode=process: a restart
    # (qs-restart.sh) must not take down what the shell launched (AI panel
    # terminals, scripts); apps from the launcher go through `uwsm app`
    # anyway. A wedged shell gets SIGKILLed after 5s instead of 90s.
    quickshell = desktopService {
      description = "Quickshell";
      exec = "${pkgs.quickshell}/bin/qs";
      # It reads the settings once; a working copy reloads by itself
      triggers = [ (builtins.hashString "sha256" (builtins.toJSON sukashi.settings)) ]
        ++ lib.optional (sukashi.checkout == null) ../shell;
      after = [ "awww-daemon.service" ];
      service = {
        KillMode = "process";
        TimeoutStopSec = 5;
      };
    };

    # Tray apps quit with their last window
    panel-watch = desktopService {
      description = "Hyprland panel watcher";
      exec = "%h/.config/isola/scripts/panel-watch.sh";
    };

    cliphist-text = desktopService {
      description = "Clipboard history (text)";
      exec = "${pkgs.wl-clipboard}/bin/wl-paste --type text --watch ${pkgs.cliphist}/bin/cliphist store";
    };
    cliphist-image = desktopService {
      description = "Clipboard history (images)";
      exec = "${pkgs.wl-clipboard}/bin/wl-paste --type image --watch ${pkgs.cliphist}/bin/cliphist store";
    };

    # Night light, toggled on demand (SUPER CTRL + N / quick settings), so
    # no WantedBy: the toggle starts/stops the unit and the bar reads its
    # state. A `uwsm app` launch cannot be found by pgrep -x (the kernel
    # names the process after the truncated path), so a unit is the clean
    # way to own it.
    hyprsunset = desktopService {
      description = "Night light (hyprsunset)";
      exec = "${pkgs.hyprsunset}/bin/hyprsunset --temperature 4000";
    } // { Install = { }; };
  };

  # ---------------------------------------------------------------------------
  # uwsm environment. Sourced before the compositor starts and exported into
  # the systemd user environment, so every unit and every `uwsm app` sees
  # it (Hyprland's `env` keyword only reaches the compositor's own
  # children). Format: shell `export`.
  xdg.configFile."uwsm/env".text = ''
    # Chromium/Electron apps run Wayland-native (the NixOS wrappers add the
    # ozone flags when this is set)
    export NIXOS_OZONE_WL=1
    # home-manager session variables
    . ${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh
    export XCURSOR_SIZE=24
    export XCURSOR_THEME=Bibata-Modern-Ice
    export MOZ_ENABLE_WAYLAND=1
    export QT_QPA_PLATFORM=wayland
    export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
    # GLib finds no timezone on NixOS without it (GNOME Calendar aborts)
    export TZDIR=/etc/zoneinfo
  '';
  xdg.configFile."uwsm/env-hyprland".text = ''
    # uwsm owns graphical-session.target. Hyprland's built-in
    # hyprland-session.target handling (0.56+) would stop the target on
    # exit behind uwsm's back - keep it out of the way.
    export HYPRLAND_NO_SD_TARGET=1
  '';

  # ---------------------------------------------------------------------------
  # Hyprland
  # ---------------------------------------------------------------------------
  wayland.windowManager.hyprland = {
    enable = true;
    # The NixOS module (programs.hyprland) owns the Hyprland and portal
    # packages; home-manager only generates the config (a second portal
    # package in the per-user profile would hide the gtk/gnome portals).
    # Plugins still load: the generated config uses their absolute paths.
    package = null;
    portalPackage = null;
    # Lua config (Hyprland 0.56 deprecates the hyprlang format): the whole
    # configuration is config/hypr/hyprland.lua, installed as
    # ~/.config/hypr/hyprland.lua. home-manager only adds the plugin load on
    # start; the plugin re-runs the config once loaded (hyprglass block).
    configType = "lua";

    # uwsm starts Hyprland and manages the session targets; the home-manager
    # integration would fight it (Hyprland wiki: disable it under uwsm)
    systemd.enable = false;

    # Liquid Glass effect on transparent windows (see hyprglass.nix)
    # Built against the same Hyprland the system runs (one nixpkgs)
    plugins = [ (pkgs.callPackage ./hyprglass.nix { }) ];

    extraConfig = hyprlandConfig;
  };
}
