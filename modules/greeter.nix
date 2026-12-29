# =============================================================================
# Login screen: greetd with the shell's own greeter (shell/
# greeter.qml), the same look as the lock screen.
#
#   boot -> greetd -> greeter-start -> bare Hyprland -> Quickshell
#        -> password -> greetd (PAM) -> the chosen session
#
# Nobody can be locked out: when the greeter is not on screen within 20 s, or
# ends without a login, greeter-start hands over to tuigreet, a text login.
# Ctrl+Alt+F2 has a plain console login as always.
#
# The greeter runs as its own user from the Nix store and cannot read a home
# directory, so the look (palette, surface, wallpaper, display scale) is copied
# to /var/lib/greeter-look at boot and whenever it changes. The copy runs as
# the user it belongs to.
# =============================================================================
{ config, lib, pkgs, ... }:

let
  cfg = config.services.quickshellGreeter;
  xkb = config.services.xserver.xkb;
  lookDir = "/var/lib/greeter-look";
  homeDir = "/var/lib/greeter";
  sessionData = config.services.displayManager.sessionData;

  # The installed session entries as the greeter shows them. An entry with a
  # uwsm variant is left out: the plain one starts a bare compositor without
  # the desktop's units.
  sessions = pkgs.runCommand "greeter-sessions" { nativeBuildInputs = [ pkgs.python3 ]; } ''
    python3 - "${sessionData.desktops}/share/wayland-sessions" "${toString sessionData.autologinSession}" <<'PY'
    import configparser, json, os, pathlib, re, sys
    found = {}
    for path in sorted(pathlib.Path(sys.argv[1]).glob("*.desktop")):
        entry = configparser.ConfigParser(interpolation=None, strict=False)
        entry.optionxform = str
        entry.read(path)
        e = entry["Desktop Entry"]
        if e.get("Hidden") == "true" or e.get("NoDisplay") == "true":
            continue
        found[path.stem] = {
            "key": path.stem,
            "label": re.sub(r"\s*\(.*\)$", "", e["Name"]),
            "exec": re.sub(r"\s%[a-zA-Z]", "", e["Exec"]),
            "desktop": e.get("DesktopNames", path.stem).strip(";").replace(";", ":"),
        }
    listed = [s for k, s in found.items() if k + "-uwsm" not in found]
    # GNOME ships the same session under two names
    listed = list({s["label"]: s for s in reversed(listed)}.values())[::-1]
    preferred = sys.argv[2] if any(s["key"] == sys.argv[2] for s in listed) else listed[0]["key"]
    listed.sort(key=lambda s: s["key"] != preferred)
    out = pathlib.Path(os.environ["out"])
    out.mkdir()
    (out / "sessions.json").write_text(json.dumps({"preferred": preferred, "sessions": listed}, indent=1))
    (out / "default-command").write_text(listed[0]["exec"])
    PY
  '';

  hyprlandConfig = pkgs.writeText "greeter-hyprland.lua" ''
    -- Display scale and HDR as in the session
    display_mode = "${cfg.monitorMode}"
    dofile("${../config/hypr/session.lua}")
    display_apply()

    hl.config({
      input = { kb_layout = "${xkb.layout}", kb_variant = "${cfg.keyboardVariant}" },
      general = { border_size = 0 },
      animations = { enabled = false }, -- the greeter fades by itself
      misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        disable_watchdog_warning = true,
        background_color = "rgba(000000ff)",
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
      },
      ecosystem = { no_update_news = true, no_donation_nag = true },
    })

    hl.on("hyprland.start", function()
      hl.exec_cmd("systemd-cat -t greeter-ui qs -p ${../shell}/greeter.qml; hyprctl dispatch 'hl.dsp.exit()'")
    end)
  '';

  greeterStart = pkgs.writeShellApplication {
    name = "greeter-start";
    # The session's own Hyprland: hyprctl has to match it
    runtimeInputs = [
      config.programs.hyprland.package
      pkgs.quickshell
      pkgs.tuigreet
      pkgs.coreutils
      pkgs.getent
      config.systemd.package
    ];
    text = ''
      export QS_GREETER=1
      export QS_STATE_DIR=${lookDir}
      export QS_GREETER_SESSIONS=${sessions}/sessions.json
      export QS_GREETER_MEMORY=${homeDir}/last-login.json
      export HOME=${homeDir}
      export XCURSOR_THEME=${cfg.cursorTheme.name}
      export XCURSOR_PATH=${cfg.cursorTheme.package}/share/icons
      export XCURSOR_SIZE=24
      export QT_QPA_PLATFORM=wayland
      export XDG_CURRENT_DESKTOP=Hyprland

      state="$XDG_RUNTIME_DIR/greeter.state"
      rm -f "$state"
      read_state() { cat "$state" 2>/dev/null || true; }

      systemd-cat -t greeter Hyprland --config ${hyprlandConfig} &
      pid=$!
      for _ in $(seq 200); do
        if [ -s "$state" ] || ! kill -0 "$pid" 2>/dev/null; then break; fi
        sleep 0.1
      done
      if [ -s "$state" ]; then
        wait "$pid" || true
        [ "$(read_state)" = launched ] && exit 0
      else
        kill "$pid" 2>/dev/null || true
        for _ in $(seq 20); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
        kill -KILL "$pid" 2>/dev/null || true
      fi

      echo "the greeter did not finish a login - text login instead" | systemd-cat -t greeter -p err
      exec tuigreet --time --sessions ${sessionData.desktops}/share/wayland-sessions \
        --cmd "$(cat ${sessions}/default-command)"
    '';
  };

  copyLook = pkgs.writeShellApplication {
    name = "greeter-look";
    runtimeInputs = [ pkgs.coreutils pkgs.diffutils ];
    text = ''
      src="$HOME/.local/state/quickshell"
      cd ${lookDir}
      # Replaced in one step, so the greeter never reads half a file
      put() { # <source> <name>
        cmp -s "$1" "$2" && return
        install -m 640 "$1" "$2.new"
        mv -f "$2.new" "$2"
      }
      for f in colors.json surface-mode contrast-mode color-scheme display-scale hdr; do
        if [ -f "$src/$f" ]; then put "$src/$f" "$f"; else rm -f "$f"; fi
      done
      wall=$(cat "$src/wallpaper" 2>/dev/null || true)
      if [ -f "$wall" ]; then
        put "$wall" wallpaper-image
        echo "${lookDir}/wallpaper-image" > wallpaper
      fi
    '';
  };
  lookService = {
    unitConfig.RequiresMountsFor = [ config.users.users.${cfg.lookOf}.home ];
    serviceConfig = {
      Type = "oneshot";
      User = cfg.lookOf;
      ExecStart = lib.getExe copyLook;
      ProtectSystem = "strict";
      ProtectHome = "read-only";
      ReadWritePaths = [ lookDir ];
      PrivateTmp = true;
      NoNewPrivileges = true;
    };
  };
in
{
  options.services.quickshellGreeter = {
    enable = lib.mkEnableOption "the Quickshell login screen on greetd";
    lookOf = lib.mkOption {
      type = lib.types.str;
      description = "User whose wallpaper, palette and display scale the login screen shows.";
    };
    keyboardVariant = lib.mkOption {
      type = lib.types.str;
      default = xkb.variant;
      defaultText = lib.literalExpression "config.services.xserver.xkb.variant";
      description = "Keyboard variant for the login screen; use the session's, so a password types the same.";
    };
    monitorMode = lib.mkOption {
      type = lib.types.str;
      default = "highres";
      description = "Hyprland monitor mode; use the session's, so the picture does not switch at login.";
    };
    cursorTheme = {
      name = lib.mkOption { type = lib.types.str; default = "Bibata-Modern-Ice"; description = "Cursor theme."; };
      package = lib.mkOption { type = lib.types.package; default = pkgs.bibata-cursors; description = "Its package."; };
    };
  };

  config = lib.mkIf cfg.enable {
    services.greetd = {
      enable = true;
      settings.default_session.command = lib.getExe greeterStart;
    };

    # Mesa's shader cache, Quickshell's caches and the last login
    users.users.greeter.home = homeDir;
    fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
    systemd.tmpfiles.rules = [
      "d ${homeDir} 0700 greeter greeter -"
      # setgid: what the user copies there stays readable for the greeter
      "d ${lookDir} 2750 ${cfg.lookOf} greeter -"
    ];

    systemd.services.greeter-look = lib.recursiveUpdate lookService {
      description = "Copy the desktop's look for the login screen";
      wantedBy = [ "greetd.service" ];
      before = [ "greetd.service" ];
      after = [ "systemd-tmpfiles-setup.service" ];
    };
    # Changed while running: seen at the next logout. A theme switch writes
    # several files in a row, so it waits until that is through.
    systemd.services.greeter-look-refresh = lib.recursiveUpdate lookService {
      description = "Refresh the login screen's look";
      unitConfig.StartLimitIntervalSec = 0;
      serviceConfig.ExecStartPre = "${lib.getExe' pkgs.coreutils "sleep"} 3";
    };
    systemd.paths.greeter-look-refresh = {
      description = "Watch the desktop's look for the login screen";
      wantedBy = [ "multi-user.target" ];
      pathConfig.PathChanged = map (f: "${config.users.users.${cfg.lookOf}.home}/.local/state/quickshell/${f}")
        [ "colors.json" "surface-mode" "contrast-mode" "color-scheme" "display-scale" "hdr" "wallpaper" ];
    };
  };
}
