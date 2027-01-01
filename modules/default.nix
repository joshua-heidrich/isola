# =============================================================================
# Sukashi as a NixOS module: every option, and the parts behind them.
#   desktop.nix          Hyprland session, login screen, packages
#   home.nix             the user's half: config files and session services
#   greeter.nix          the login screen itself
#   system-update.nix    root half of the update button
#   security-fixes.nix   fixes nixpkgs does not ship yet
#   udp-counter.nix      UDP per process for the system monitor
#   known-good.nix       keeps the last proven system in the boot menu
#   secure-boot.nix      signed boot images (imported in flake.nix)
#   web-apps.nix         web apps as windows of their own (user's half)
#   zen.nix              Zen Browser in the look of the desktop (user's half)
# =============================================================================
{ config, lib, pkgs, ... }:

let
  inherit (lib) mkEnableOption mkOption types;
  cfg = config.sukashi;

  app = types.submodule ({ name, ... }: {
    options = {
      enable = mkEnableOption "this app" // { default = true; };
      label = mkOption { type = types.str; default = lib.toSentenceCase name; description = "Name in the shortcut sheet."; };
      workspace = mkOption {
        type = types.ints.between 12 99;
        description = "Its workspace. 1 to 10 are the regular ones, 11 is the AI panel.";
      };
      icon = mkOption { type = types.str; description = "Glyph in the bar (Nerd Font)."; };
      class = mkOption { type = types.str; description = "Regular expression for the class of its windows."; };
      command = mkOption { type = types.str; description = "What starts it."; };
      key = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "B";
        description = "Together with SUPER: jump to the app, and back.";
      };
    };
    # A web app of the same name brings everything but the place and the look
    config = lib.mkIf (cfg.webApps ? ${name}) {
      label = lib.mkDefault cfg.webApps.${name}.label;
      class = lib.mkDefault (lib.escapeRegex cfg.webApps.${name}.class);
      command = lib.mkDefault "webapp-${name}.desktop";
    };
  });

  webApp = types.submodule ({ name, config, ... }: {
    options = {
      label = mkOption { type = types.str; default = lib.toSentenceCase name; description = "Name in the launcher and the shortcut sheet."; };
      genericName = mkOption { type = types.nullOr types.str; default = null; example = "Email"; description = "What it is; the launcher finds it by this too."; };
      url = mkOption { type = types.strMatching "https?://.+"; description = "Its address."; };
      icon = mkOption {
        type = types.either types.path types.str;
        default = "web-browser";
        example = "gmail";
        description = "Name of an icon in the Papirus theme, or a PNG or SVG file.";
      };
      categories = mkOption { type = types.listOf types.str; default = [ "Network" ]; description = "Categories of the desktop entry."; };
      shortcut = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "SUPER + SHIFT + E";
        description = "Opens it.";
      };
      class = mkOption {
        type = types.str;
        readOnly = true;
        description = "Class of its window. Chrome derives it from the address.";
      };
    };
    # https://www.google.com/maps/?hl=en -> chrome-www.google.com__maps_-Default
    config.class =
      let
        parts = builtins.match "https?://([^/:?#]+)(:[0-9]+)?(/[^?#]*)?.*" config.url;
        path = builtins.elemAt parts 2;
      in
      "chrome-" + lib.replaceStrings [ "/" ] [ "_" ]
        "${builtins.elemAt parts 0}_${if path == null then "/" else path}" + "-Default";
  });
in
{
  imports = [
    ./desktop.nix
    ./greeter.nix
    ./system-update.nix
    ./security-fixes.nix
    ./udp-counter.nix
    ./known-good.nix
  ] ++ map (name:
    let path = lib.splitString "." name;
    in lib.mkAliasOptionModule ([ "isola" ] ++ path) ([ "sukashi" ] ++ path)
  ) [
    # Old flakes can keep setting these, even across imports and mkIf.
    "enable" "user" "apps" "webApps" "weather" "player" "monitorMode"
    "ai.enable" "ai.packages" "chrome.enable" "chrome.flags" "chrome.passwordsKey"
    "zen.enable" "zen.profile" "terminal.program" "terminal.package"
    "hyprland.extraConfig" "gnomeSession" "checkout" "knownGood.enable" "secureBoot.enable"
  ];

  options.sukashi = {
    enable = mkEnableOption "the Sukashi desktop";

    user = mkOption {
      type = types.str;
      example = "alice";
      description = "Whose desktop this is. The user itself is declared as usual (users.users).";
    };

    apps = mkOption {
      type = types.attrsOf app;
      description = ''
        Apps with a workspace of their own, an icon in the bar and a key.
        Pressing the key starts the app or jumps to it, pressing it again
        jumps back. The app itself still has to be installed. A web app of
        the same name (sukashi.webApps) fills in label, class and command.
      '';
    };

    webApps = mkOption {
      type = types.attrsOf webApp;
      default = { };
      example = lib.literalExpression ''
        {
          gmail = { url = "https://mail.google.com/"; icon = "gmail"; shortcut = "SUPER + SHIFT + E"; };
        }
      '';
      description = ''
        Web pages as apps: a window without tabs and address bar, with an
        entry in the launcher. They run in Chrome (sukashi.chrome.enable). For
        a workspace of its own, give it an entry in sukashi.apps.
      '';
    };

    weather = mkOption {
      type = types.nullOr (types.submodule {
        options = {
          city = mkOption { type = types.str; description = "Name in the weather island."; };
          latitude = mkOption { type = types.number; description = "Latitude in degrees."; };
          longitude = mkOption { type = types.number; description = "Longitude in degrees."; };
        };
      });
      default = null;
      example = { city = "Reykjavik"; latitude = 64.15; longitude = -21.94; };
      description = "Place for the weather in the bar (sent to open-meteo.com). Without one there is no weather.";
    };

    player = mkOption {
      type = types.str;
      default = "";
      example = "spotify";
      description = "The media pill only follows players with this in their name. Empty: any player except browsers.";
    };

    ai = {
      enable = mkEnableOption "the AI workspace: chats with Claude Code, Codex, Antigravity (Google) or OpenCode from the launcher and the bar";
      packages = mkOption {
        type = types.listOf types.package;
        default = with pkgs; [ claude-code codex antigravity-cli opencode ];
        defaultText = lib.literalExpression "with pkgs; [ claude-code codex antigravity-cli opencode ]";
        description = "The command line tools behind it. Claude Code also reviews the findings of the security scan.";
      };
    };

    chrome = {
      enable = mkEnableOption "Google Chrome in the colors of the wallpaper, and the island with its saved passwords";
      flags = mkOption {
        type = types.listOf types.str;
        default = [ "--gtk-version=4" ];
        description = "Command line flags. GTK 4 makes its dialogs follow the palette.";
      };
      passwordsKey = mkOption {
        type = types.str;
        default = "SUPER + SHIFT + P";
        description = "Opens the passwords island.";
      };
    };

    zen = {
      enable = mkEnableOption "Zen Browser in the colors of the wallpaper. Needs zen-browser.homeModules.beta from github:0xc000022070/zen-browser-flake in the Home Manager imports";
      profile = mkOption { type = types.str; default = "default"; description = "The profile that gets the look."; };
    };

    terminal = {
      program = mkOption {
        type = types.enum [ "kitty" "sukashi-terminal" "isola-terminal" ];
        default = "kitty";
        description = ''
          The terminal behind SUPER + Return and the AI workspace. sukashi-terminal is
          Sukashi's own, made for the glass; it needs `sukashi.terminal.package`. kitty
          stays installed either way.
        '';
      };
      package = mkOption {
        type = types.nullOr types.package;
        default = null;
        example = lib.literalExpression "inputs.sukashi-terminal.packages.x86_64-linux.default";
        description = ''
          The package with `bin/sukashi-terminal`. It is not in nixpkgs and not an input of
          this flake: whoever wants it hands it in from a flake or path of their own.
          Without it everything evaluates and builds, with kitty as the terminal.
        '';
      };
    };

    monitorMode = mkOption {
      type = types.str;
      default = "highres";
      example = "2560x1440@144";
      description = ''
        Mode for every monitor, as Hyprland writes it. "highres" is the
        largest one at its best refresh rate; "preferred" is what the monitor
        asks for, often only 60 Hz.
      '';
    };

    hyprland.extraConfig = mkOption {
      type = types.lines;
      default = "";
      example = ''
        section("Mine")
        bind("SUPER + SHIFT + X", "Calculator", exec(app .. "gnome-calculator"))
      '';
      description = ''
        Lua appended to the Hyprland config. The helpers section(), bind(),
        exec() and script() are in scope; binds made with them show up in the
        shortcut sheet.
      '';
    };

    gnomeSession = mkEnableOption "GNOME as a second session to choose at login" // { default = true; };

    checkout = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/home/alice/sukashi";
      description = ''
        Working copy of this repository. The shell, the scripts and the
        config files are then linked there instead of into the Nix store, so
        a change is live without a rebuild. For working on Sukashi.
      '';
    };
  };

  config = lib.mkIf config.sukashi.enable {
    sukashi.apps.browser = lib.mapAttrs (_: lib.mkDefault) {
      workspace = 15;
      icon = "󰈹";
      class = "firefox";
      command = "firefox";
      key = "B";
    };
    assertions = [
      {
        assertion = config.users.users.${config.sukashi.user}.isNormalUser or false;
        message = "sukashi.user: ${config.sukashi.user} is not a normal user of this system (users.users).";
      }
      {
        assertion = let ws = lib.mapAttrsToList (_: a: a.workspace) config.sukashi.apps; in lib.allUnique ws;
        message = "sukashi.apps: two apps share a workspace.";
      }
      {
        assertion = cfg.terminal.program == "kitty" || cfg.terminal.package != null;
        message = "sukashi.terminal.program needs sukashi.terminal.package.";
      }
      {
        assertion = cfg.webApps == { } || cfg.chrome.enable;
        message = "sukashi.webApps run in Chrome: set sukashi.chrome.enable.";
      }
    ];
  };
}
