# Options that a VM test cannot cover, because they need unfree or foreign
# programs or the firmware: web apps, Zen, Secure Boot. Evaluates a system with
# all of them and looks at what comes out.
#   nix build .#checks.x86_64-linux.options -L
{ nixpkgs, pkgs, sukashi }:

let
  inherit (pkgs) lib;
  system = nixpkgs.lib.nixosSystem {
    modules = [
      sukashi
      {
        nixpkgs.hostPlatform = "x86_64-linux";
        nixpkgs.config.allowUnfree = true;
        system.stateVersion = "27.05";
        fileSystems."/" = { device = "/dev/vda"; fsType = "ext4"; };
        boot.loader.systemd-boot.enable = true;
        users.users.alice.isNormalUser = true;
        # A previous configuration can migrate one setting at a time.
        isola.chrome.enable = true;
        isola.apps.chat = { workspace = 16; icon = "c"; key = "W"; };
        sukashi = {
          enable = true;
          user = "alice";
          zen.enable = true;
          secureBoot.enable = true;
          webApps = {
            mail = { url = "https://mail.example.org/"; shortcut = "SUPER + SHIFT + E"; };
            maps = { url = "https://www.example.org:8443/maps/?hl=en"; icon = ../assets/logo.svg; };
            chat = { label = "The Chat"; url = "https://chat.example.org"; };
          };
          terminal = { program = "sukashi-terminal"; package = pkgs.hello; };
        };
        # Stands in for the module of zen-browser-flake
        home-manager.users.alice.options.programs.zen-browser = lib.mkOption { type = (pkgs.formats.json { }).type; };
      }
    ];
  };
  cfg = system.config;
  home = cfg.home-manager.users.alice;
  entries = home.xdg.desktopEntries;
  zen = home.programs.zen-browser.profiles.default;

  expect = {
    "Sukashi in os-release" = cfg.system.nixos.distroName == "Sukashi"
      && cfg.system.nixos.extraOSReleaseArgs.LOGO == "sukashi";
    "one settings file for both generations" = cfg.environment.etc."sukashi/settings.json".text
      == cfg.environment.etc."isola/settings.json".text;
    "old and new options agree" = cfg.isola.user == cfg.sukashi.user && cfg.sukashi.chrome.enable;
    "class of a plain address" = cfg.sukashi.webApps.mail.class == "chrome-mail.example.org__-Default";
    "class with port, path and query" = cfg.sukashi.webApps.maps.class == "chrome-www.example.org__maps_-Default";
    "class without a path" = cfg.sukashi.webApps.chat.class == "chrome-chat.example.org__-Default";
    "an app takes over its web app" = lib.getAttrs [ "label" "class" "command" ] cfg.sukashi.apps.chat
      == { label = "The Chat"; class = "chrome-chat\\.example\\.org__-Default"; command = "webapp-chat.desktop"; };
    "launcher entry" = entries.webapp-mail.exec == "google-chrome-stable --app=https://mail.example.org/";
    "icon from a file" = entries.webapp-maps.icon == "webapp-maps"
      && home.xdg.dataFile ? "icons/hicolor/scalable/apps/webapp-maps.svg";
    "Zen reads the palette first" = lib.hasPrefix
      ''@import url("file:///home/alice/.local/state/theme/zen-colors.css");'' zen.userChrome;
    "Zen's hook" = home.xdg.configFile ? "isola/theme.d/zen";
    "lanzaboote instead of systemd-boot" = cfg.boot.lanzaboote.enable && !cfg.boot.loader.systemd-boot.enable;
    "the terminal is there" = lib.elem pkgs.hello cfg.environment.systemPackages;
    "the scripts know the terminal" = home.xdg.configFile."isola/terminal".text == "sukashi-terminal\n";
    "programs that need a terminal get it" = cfg.environment.etc."xdg/xdg-terminals.list".text == "sukashi-terminal.desktop\nkitty.desktop\n";
    "no failed assertion" = lib.all (a: a.assertion) (cfg.assertions ++ home.assertions);
  };
  wrong = lib.attrNames (lib.filterAttrs (_: ok: !ok) expect);
in
assert lib.assertMsg (wrong == [ ]) "tests/options.nix: ${lib.concatStringsSep "; " wrong}";

pkgs.runCommand "sukashi-options-test" { nativeBuildInputs = [ pkgs.python3 pkgs.lua5_4 ]; } ''
  cp ${home.xdg.configFile."hypr/hyprland.lua".source} hyprland.lua
  luac -p hyprland.lua
  grep -qxF 'local term    = app .. "sukashi-terminal"' hyprland.lua
  HOME=$TMPDIR python3 ${../scripts/keybindings-list.py} hyprland.lua > sheet.json
  python3 - <<'PY'
  import json
  sheet = {s["title"]: [r["label"] for r in s["rows"]] for s in json.load(open("sheet.json"))}
  assert sheet["Web apps"] == ["Mail"], sheet
  assert "The Chat workspace" in sheet["Apps"], sheet
  PY
  # The boot loader's wrapper went through shellcheck when it was built
  test -x ${cfg.boot.lanzaboote.package}/bin/lzbt
  touch $out
''
