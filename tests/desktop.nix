# =============================================================================
# A fresh Sukashi system from boot to every island: logs in at the login screen
# with an empty home, waits for the shell, and opens what the shell can open.
# The screenshots end up in the result.
# Three parts that can run side by side:
#   nix build .#checks.x86_64-linux.desktop-{islands,looks,sheets} -L
#   islands  what opens out of the bar
#   looks    looks and materials that are added to the shell, and taken away again
#   sheets   the fullscreen sheets, the wallpapers and the terminal
# =============================================================================
{ pkgs, sukashi, part }:

let
  targets = {
    islands = [ "launcher" "calendar" "weather" "media" "notifications" "quicksettings" "capture" "power" "sound" ];
    looks = [ ];
    sheets = [ "shortcuts" "activity" "update" "wallpaper" "speedtest" ];
  }.${part};
in

pkgs.testers.runNixOSTest {
  name = "sukashi-desktop-${part}";
  skipTypeCheck = true;
  # The module sets nixpkgs options of its own
  node.pkgsReadOnly = false;

  nodes.machine = {
    imports = [ sukashi ];
    # Looks and a material to add (docs/desktop.md, "Looks"): one that paints the islands and
    # acts something out, one with a bar and a scene of its own, and one that is broken
    environment.etc."looks/plain/Look.qml".text = ''
      import QtQuick
      import qs.theme
      QtObject {
        property string label: "Plain"
        property var skin: ({ islandRadius: 6, accent: "#ff0000" })
        property Component stage: Component { Item {
          id: act
          property bool playing: false
          property var place; property string wallpaper     // (Stage.qml sets them)
          Timer { id: end; interval: 3000; onTriggered: act.playing = false }
          function play() { playing = true; end.restart(); }
          function opened(rect, app) { play(); } function closed(rect) { play(); } function switched(way) { play(); }
          function noticed() { play(); } function passed() { play(); } function finished() { play(); }
        } }
      }
    '';
    environment.etc."looks/staged/Look.qml".text = ''
      import QtQuick
      import qs.theme
      import qs.services
      QtObject {
        property string label: "Staged"
        readonly property var materials: ["glass"]
        readonly property string optics: "matter"
        property var skin: ({ clearType: true })
        property Component bar: Component { Text { text: "bar"; Component.onCompleted: for (const n of ["center", "capture", "right"]) Looks.bar.registerPill(n, this) } }
        property var scenes: ({ shortcuts: Qt.resolvedUrl("Shown.qml"), confirm: Qt.resolvedUrl("Shown.qml") })
      }
    '';
    environment.etc."looks/staged/Shown.qml".text = ''
      import QtQuick
      Text { required property var panel; text: "scene"; font.pixelSize: 200 }
    '';
    environment.etc."looks/broken/Look.qml".text = "import QtQuick\nNothing { }";
    environment.etc."looks/materials/paper/material.json".text = ''{ "label": "Paper", "framed": true }'';
    environment.etc."looks/materials/paper/material.lua".text = "return { frame = { border = 4, inactive_opacity = 1.0, dim = false } }";
    users.users.alice = { isNormalUser = true; description = "Alice"; password = "correct horse"; extraGroups = [ "wheel" ]; };
    sukashi = {
      enable = true;
      user = "alice";
      monitorMode = "preferred";
      weather = { city = "Reykjavik"; latitude = 64.15; longitude = -21.94; };
      # A stand-in for a music player
      player = "sukashi-player";
      apps.music = { workspace = 14; icon = "󰝚"; class = "sukashi-player"; command = "kitty --class sukashi-player"; key = "M"; };
      hyprland.extraConfig = ''
        section("Mine")
        bind("SUPER + SHIFT + X", "Terminal again", exec(term))
      '';
    };
    virtualisation = {
      memorySize = 6144;
      cores = 6;
      qemu.options = [ "-vga none -device virtio-gpu-pci,xres=2560,yres=1440" ];
    };
  };

  testScript = ''
    import json

    def alice(cmd):
        return (
            "su - alice -c 'export XDG_RUNTIME_DIR=/run/user/$(id -u);"
            " export WAYLAND_DISPLAY=$(cd $XDG_RUNTIME_DIR; ls -d wayland-? | tail -1);"
            " export HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1); " + cmd + "'")
    def user(cmd):
        return machine.succeed(alice(cmd))

    machine.wait_until_succeeds("grep ready /run/user/$(id -u greeter)/greeter.state", timeout=60)
    machine.sleep(3)
    machine.screenshot("0-login")
    machine.send_chars("correct horse\n")

    with subtest("the desktop comes up"):
        machine.wait_until_succeeds("systemctl --user -M alice@ is-active quickshell.service", timeout=60)
        machine.wait_until_succeeds("journalctl _SYSTEMD_USER_UNIT=quickshell.service | grep 'Configuration Loaded'", timeout=60)
        machine.wait_until_succeeds("test -s /home/alice/.local/state/quickshell/colors.json", timeout=60)
        # (without a graphics card the first picture of the glass takes the compositor a while)
        machine.wait_until_succeeds(alice("timeout 1 hyprctl version"), timeout=120)
        machine.sleep(6)
        machine.screenshot("1-desktop")

    with subtest("the compositor accepts its config"):
        errors = user("hyprctl configerrors")
        assert errors.strip() in ("", "no errors"), errors
        assert "hyprglass" in user("hyprctl plugin list"), "hyprglass is not loaded"

    with subtest("no part of the session failed"):
        failed = machine.succeed("systemctl --user -M alice@ --failed --no-legend --plain")
        assert not failed.strip(), failed

    with subtest("binds reach the shortcut sheet"):
        sheet = user("~/.config/isola/scripts/keybindings-list.py")
        for label in ("Terminal again", "Browser workspace", "App launcher"):
            assert label in sheet, f"{label} is missing"
        assert "AI session" not in sheet

    with subtest("the player opens on its workspace and stays there"):
        user("systemd-run --user --quiet uwsm app -- kitty --class sukashi-player")
        machine.wait_until_succeeds("pgrep -u alice -f class.sukashi-player", timeout=20)
        machine.sleep(4)
        windows = json.loads(user("hyprctl clients -j"))
        assert [w["workspace"]["id"] for w in windows if w["class"] == "sukashi-player"] == [14], windows
        assert json.loads(user("hyprctl activeworkspace -j"))["id"] != 14, "it took the focus"
        machine.send_key("meta_l-m")
        machine.sleep(2)
        assert json.loads(user("hyprctl activeworkspace -j"))["id"] == 14, "its key does not go there"
        machine.send_key("meta_l-m")
        machine.sleep(2)
        machine.succeed("pkill -u alice -f class.sukashi-player")

    with subtest("all of them open"):
        for n, target in enumerate(${builtins.toJSON targets}):
            user(f"qs ipc call {target} toggle")
            machine.sleep(3)
            machine.screenshot(f"2-{n}-{target}")
            if target == "sound":
                assert "true" in user("qs ipc call sound opened")
                assert "glass-sheet" not in user("hyprctl layers")
            user(f"qs ipc call {target} toggle")
            machine.sleep(1)
            if target == "sound":
                assert "false" in user("qs ipc call sound opened")

  '' + pkgs.lib.optionalString (part == "designs") ''
    def state(name):
        return machine.succeed(f"cat /home/alice/.local/state/quickshell/{name}").strip()
    def border():
        return json.loads(user("hyprctl -j getoption general:border_size"))["int"]
    def restart():
        user("systemctl --user restart quickshell")
        machine.sleep(6)

    with subtest("alone there is one look, and nothing to choose"):
        machine.fail("su alice -c '~/.config/isola/scripts/bar-style.sh plain'")
        machine.fail("su alice -c '~/.config/isola/scripts/surface-set.sh paper'")
        user("qs ipc call quicksettings toggle; qs ipc call quicksettings page look")
        machine.sleep(3)
        machine.screenshot("2-alone")
        user("qs ipc call quicksettings toggle")

    with subtest("looks and materials can be added"):
        user("mkdir -p ~/.config/isola; rm -rf ~/.config/isola/looks; cp -rL /etc/looks ~/.config/isola/looks; chmod -R u+w ~/.config/isola/looks")
        restart()
        for look in ["plain", "staged"]:
            user(f"~/.config/isola/scripts/bar-style.sh {look}")
            machine.sleep(3)
            machine.screenshot(f"3-{look}")
            for target in ["calendar", "quicksettings", "shortcuts"]:
                user(f"qs ipc call {target} toggle")
                machine.sleep(2)
                machine.screenshot(f"3-{look}-{target}")
                if target == "shortcuts":
                    assert ("true" in user("qs ipc call shortcuts scene")) == (look == "staged"), f"{look}: wrong place for the sheet"
                user(f"qs ipc call {target} toggle")
                machine.sleep(1)
        # A look that only exists in glass gives way to Sukashi when another material is chosen
        user("~/.config/isola/scripts/surface-set.sh paper")
        machine.sleep(2)
        assert state("bar-style") == "pills" and state("surface-mode") == "paper" and border() == 4
        machine.screenshot("3-paper")
        # And takes glass when it is chosen itself
        user("~/.config/isola/scripts/bar-style.sh staged")
        machine.sleep(2)
        assert state("surface-mode") == "glass" and border() == 0
        user("~/.config/isola/scripts/bar-style.sh plain")
        assert state("surface-mode") == "paper", "the material of before did not come back"
        errors = user("hyprctl configerrors")
        assert errors.strip() in ("", "no errors"), errors

    import time
    def playing():
        return "isola-stage" in user("hyprctl layers")
    def waits(what, goal):
        for _ in range(150):
            if playing() == goal:
                return
            time.sleep(0.1)
        raise Exception(what)

    with subtest("a look acts something out"):
        user("~/.config/isola/scripts/toggle-effects.sh on")
        machine.sleep(6)
        waits("it does not end", False)
        for act in ["switched 1", "noticed", "finished"]:
            user(f"qs ipc call stage {act}")
            waits(f"nothing plays: {act}", True)
            waits(f"it does not end: {act}", False)
        user("~/.config/isola/scripts/toggle-effects.sh off")
        machine.sleep(2)
        user("qs ipc call stage finished")
        machine.sleep(1)
        assert not playing(), "the effects are off, but something plays"

    with subtest("taken away, it is Sukashi again"):
        user("rm -r ~/.config/isola/looks")
        restart()
        user("~/.config/isola/scripts/surface-set.sh apply")
        machine.sleep(2)
        assert border() == 0, "the frame of the material stays"
        assert "background_opacity 0.30" in user("cat ~/.local/state/theme/kitty-mode.conf"), "the terminal is not milk"
        user("qs ipc call shortcuts toggle")
        machine.sleep(3)
        machine.screenshot("4-sukashi")
        assert "glass-sheet" in user("hyprctl layers"), "the sheet is not in milk"
        log = machine.succeed("journalctl _UID=$(id -u alice) --no-pager | grep -E '((Looks|SceneLoader|SheetStage|modules/Bar|modules/Stage|LookPage|LookTile)[^ ]*\\.qml.*(Error|Unable|Cannot|loop)|Look (plain|staged):)' || true")
        assert log == "", log

  '' + pkgs.lib.optionalString (part == "islands") ''
    with subtest("glass"):
        user("systemd-run --user --quiet --unit=pane uwsm app -- kitty")
        machine.sleep(6)
        user("qs ipc call quicksettings toggle")
        machine.sleep(3)
        machine.screenshot("2-glass")
        assert "Sukashi Glass" in user("fc-list : family"), "the typeface is missing"
        assert "qs-bar" in user("hyprctl layers"), "the shell is gone"
        # In milk what covers the screen is a sheet, quick settings as well
        assert "glass-sheet" in user("hyprctl layers"), "quick settings are no sheet"
        user("qs ipc call quicksettings toggle")
        machine.sleep(2)
        assert "glass-sheet" not in user("hyprctl layers"), "the sheet of the quick settings stays"
        machine.screenshot("2-glass-terminal")
        for target in ["shortcuts", "activity", "update", "audit", "wallpaper", "speedtest"]:
            user(f"qs ipc call {target} toggle")
            machine.sleep(3)
            machine.screenshot(f"2-glass-{target}")
            assert "glass-sheet" in user("hyprctl layers"), f"{target} did not open"
            machine.send_key("esc")
            machine.sleep(2)
            assert "glass-sheet" not in user("hyprctl layers"), f"Escape does not close {target}"
        assert "false" in user("qs ipc call shortcuts scene"), "a scene without a look that has one"
        # The terminal is handed over to the plugin
        mode = user("cat ~/.local/state/theme/kitty-mode.conf")
        assert "background_opacity 0.30" in mode and "transparent_background_colors" in mode, mode
        assert user("cat ~/.local/state/theme/terminal-dyes").startswith("#"), "no colors for the cells"
        errors = user("hyprctl configerrors")
        assert errors.strip() in ("", "no errors"), errors
        # Without a shader that compiles the plugin falls back to its own glass
        log = machine.succeed("cat /run/user/$(id -u alice)/hypr/*/hyprland.log; journalctl _UID=$(id -u alice) --no-pager")
        assert "liquid glass shader failed" not in log, "the glass shader does not compile"
        broken = [l for l in log.splitlines() if ("modules/" in l or "liquid/" in l)
                  and any(w in l for w in ("Error", "Unable to assign", "Cannot", "Binding loop"))]
        assert not broken, "\n".join(broken)
        machine.succeed("pkill -u alice kitty")
        machine.sleep(2)

    def asking():
        return "glass-sheet" in user("hyprctl layers")
    def ask(unit):
        user(f"systemd-run --user --quiet --unit={unit} --property=RemainAfterExit=yes"
             " pkexec --disable-internal-agent /run/current-system/sw/bin/true")
        machine.sleep(3)
        assert asking(), "no password prompt"

    with subtest("a password prompt closes by itself"):
        ask("ask-right")
        machine.send_chars("wrong\n")
        machine.sleep(5)
        machine.screenshot("3-password-wrong")
        assert asking(), "a wrong password closed the prompt"
        machine.send_chars("correct horse\n")
        machine.wait_until_succeeds("systemctl --user -M alice@ show -P SubState ask-right | grep exited", timeout=20)
        machine.sleep(3)
        machine.screenshot("3-password-right")
        assert not asking(), "the prompt stays although the password was accepted"

    with subtest("so does one whose program is gone"):
        ask("ask-gone")
        machine.succeed("systemctl --user -M alice@ kill --signal=KILL ask-gone")
        machine.sleep(4)
        assert not asking(), "the prompt stays although nobody asks any more"

    with subtest("hypridle can lock, and the password opens it"):
        machine.succeed("systemctl --user -M alice@ is-active hypridle.service")
        user("loginctl lock-session $(loginctl show-user alice -P Display)")
        state = "/run/user/$(id -u alice)/qs-lock.state"
        machine.wait_until_succeeds(f"grep -x locked {state}", timeout=20)
        machine.sleep(2)
        machine.send_chars("correct horse\n")
        machine.wait_until_fails(f"grep -x locked {state}", timeout=20)
        machine.fail("pgrep -x hyprlock")

    with subtest("sleep waits for an inhibitor"):
        user("systemd-run --user --quiet --unit=at-work systemd-inhibit --what=sleep sleep 600")
        conf = machine.succeed("cat /home/alice/.config/hypr/hypridle.conf")
        ask_sleep = next(l.split("=", 1)[1].strip() for l in conf.splitlines() if "suspend-when-free /bin/sh" in l)
        machine.succeed(f"echo '{ask_sleep}' > /tmp/ask-sleep; chmod 755 /tmp/ask-sleep")
        user("sh /tmp/ask-sleep")
        machine.sleep(5)
        machine.succeed("systemctl --user -M alice@ is-active suspend-when-free.service")
        machine.succeed("journalctl _SYSTEMD_USER_UNIT=suspend-when-free.service | grep -i inhibit")
        user("systemctl --user stop suspend-when-free at-work")

  '' + pkgs.lib.optionalString (part == "sheets") ''
    with subtest("the wallpapers have thumbnails"):
        # One picture each, and a preview of its live version
        count = machine.succeed("ls /home/alice/Pictures/wallpapers | cut -d. -f1 | sort -u | wc -l").strip()
        machine.wait_until_succeeds(f"test $(ls /home/alice/.cache/wallpaper-thumbs/*.jpg | wc -l) -eq {count}", timeout=30)
        machine.wait_until_succeeds(f"test $(ls /home/alice/.cache/wallpaper-thumbs/*.gif | wc -l) -eq {count}", timeout=300)

    walls = "/home/alice/Pictures/wallpapers"
    def live():
        return json.loads(user("qs -p ~/.config/quickshell/wallpaper.qml ipc call livewallpaper state"))
    def colors():
        return machine.succeed("cat /home/alice/.local/state/quickshell/colors.json")

    with subtest("a video becomes a live wallpaper"):
        machine.fail("systemctl --user -M alice@ is-active live-wallpaper.service")
        before = colors()
        user(f"~/.config/isola/scripts/wallpaper-set.sh {walls}/sukashi-pixel.webm")
        machine.wait_until_succeeds("systemctl --user -M alice@ is-active live-wallpaper.service", timeout=20)
        machine.sleep(4)
        assert live()["path"] == f"{walls}/sukashi-pixel.webm" and live()["playing"] == [True], live()
        user("grim /tmp/a.png"); machine.sleep(1); user("grim /tmp/b.png")
        machine.fail("cmp /tmp/a.png /tmp/b.png")
        machine.screenshot("4-live")
        assert colors() != before, "the palette did not follow"
        still = machine.succeed("cat /home/alice/.local/state/quickshell/wallpaper").strip()
        assert still.endswith("/stills/sukashi-pixel.webm.png"), still
        machine.succeed(f"test -s {still}")

    with subtest("the terminal opens"):
        machine.send_key("meta_l-ret")
        machine.wait_until_succeeds("pgrep -u alice kitty", timeout=20)
        machine.sleep(3)
        machine.send_chars("fastfetch\n")
        machine.sleep(3)
        machine.screenshot("3-terminal")

    with subtest("a program that needs a terminal gets one"):
        # As the launcher starts it, and as others do
        machine.succeed(
            "install -d -o alice /home/alice/.local/share/applications",
            "printf '%s\\n' '[Desktop Entry]' Type=Application Name=Probe 'Exec=sleep 4242' Terminal=true"
            " > /home/alice/.local/share/applications/probe.desktop")
        for start in ("uwsm app -- probe.desktop", "xdg-terminal-exec sleep 4242"):
            user(f"systemd-run --user --quiet --collect {start}")
            machine.wait_until_succeeds("pgrep -u alice -xf 'sleep 4242'", timeout=20)
            parent = machine.succeed("ps -o comm= -p $(ps -o ppid= -p $(pgrep -u alice -xf 'sleep 4242'))")
            assert "kitty" in parent, parent
            machine.succeed("pkill -u alice -xf 'sleep 4242'")
            machine.wait_until_fails("pgrep -u alice -xf 'sleep 4242'", timeout=20)

    with subtest("behind a fullscreen window it rests"):
        machine.send_key("meta_l-f")
        machine.sleep(2)
        assert live()["playing"] == [False], live()
        machine.send_key("meta_l-f")
        machine.sleep(2)
        assert live()["playing"] == [True], live()

    with subtest("a picture ends it, the player is gone"):
        user(f"~/.config/isola/scripts/wallpaper-set.sh {walls}/sukashi-anime.jpg")
        machine.wait_until_fails("systemctl --user -M alice@ is-active live-wallpaper.service", timeout=10)
        machine.fail("systemctl --user -M alice@ is-failed live-wallpaper.service")
        assert user("cat ~/.local/state/quickshell/wallpaper").strip() == f"{walls}/sukashi-anime.jpg"
        machine.sleep(4)
        machine.screenshot("5-still")

    with subtest("still and live are one wallpaper"):
        def state():
            return [user(f"cat ~/.local/state/quickshell/{n}").strip() for n in ("wallpaper", "wallpaper-live")]
        script = "~/.config/isola/scripts/wallpaper-set.sh"
        user(f"{script} {walls}/sukashi-print.jpg live")
        machine.sleep(5)
        assert state() == [f"{walls}/sukashi-print.jpg", f"{walls}/sukashi-print.mp4"], state()
        machine.succeed("systemctl --user -M alice@ is-active live-wallpaper.service")
        machine.screenshot("6-print-live")
        # Two quick choices: the last one wins
        user(f"{script} {walls}/sukashi-print.mp4 & sleep 0.2; {script} {walls}/sukashi-print.jpg still; wait")
        machine.sleep(5)
        assert state() == [f"{walls}/sukashi-print.jpg", ""], state()
        machine.wait_until_fails("systemctl --user -M alice@ is-active live-wallpaper.service", timeout=10)

  '' + ''
    log = machine.succeed("journalctl _SYSTEMD_USER_UNIT=quickshell.service -o cat --no-pager | sed 's/\\x1b\\[[0-9;]*m//g'")
    print("\n".join(l for l in log.splitlines() if "WARN" in l or "ERROR" in l))
    for bad in ("is not a type", "is not defined", "Failed to load", "TypeError", "ReferenceError"):
        assert bad not in log, f"the shell logged: {bad}"
  '';
}
