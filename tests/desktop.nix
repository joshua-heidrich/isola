# =============================================================================
# A fresh Isola system from boot to every island: logs in at the login screen
# with an empty home, waits for the shell, and opens what the shell can open.
# The screenshots end up in the result.
# Three parts that can run side by side:
#   nix build .#checks.x86_64-linux.desktop-{islands,designs,sheets} -L
#   islands  what opens out of the bar
#   designs  every design of the shell, and what they act out on the desk
#   sheets   the fullscreen sheets, the wallpapers and the terminal
# =============================================================================
{ pkgs, isola, part }:

let
  targets = {
    islands = [ "launcher" "calendar" "weather" "media" "notifications" "quicksettings" "capture" "power" ];
    designs = [ ];
    sheets = [ "shortcuts" "activity" "update" "wallpaper" "speedtest" ];
  }.${part};
in

pkgs.testers.runNixOSTest {
  name = "isola-desktop-${part}";
  skipTypeCheck = true;
  # The module sets nixpkgs options of its own
  node.pkgsReadOnly = false;

  nodes.machine = {
    imports = [ isola ];
    # A design of the user's own (services/Looks.qml)
    environment.etc."own-look.qml".text = ''
      import QtQuick
      import qs.theme
      QtObject {
        property string label: "Plain"
        property var skin: ({ islandRadius: 6, accent: "#ff0000" })
      }
    '';
    users.users.alice = { isNormalUser = true; description = "Alice"; password = "correct horse"; extraGroups = [ "wheel" ]; };
    isola = {
      enable = true;
      user = "alice";
      monitorMode = "preferred";
      weather = { city = "Reykjavik"; latitude = 64.15; longitude = -21.94; };
      # A stand-in for a music player
      player = "isola-player";
      apps.music = { workspace = 14; icon = "󰝚"; class = "isola-player"; command = "kitty --class isola-player"; key = "M"; };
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

    def user(cmd):
        return machine.succeed(
            "su - alice -c 'export XDG_RUNTIME_DIR=/run/user/$(id -u);"
            " export WAYLAND_DISPLAY=$(cd $XDG_RUNTIME_DIR; ls -d wayland-? | tail -1);"
            " export HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1); " + cmd + "'")

    machine.wait_until_succeeds("grep ready /run/user/$(id -u greeter)/greeter.state", timeout=60)
    machine.sleep(3)
    machine.screenshot("0-login")
    machine.send_chars("correct horse\n")

    with subtest("the desktop comes up"):
        machine.wait_until_succeeds("systemctl --user -M alice@ is-active quickshell.service", timeout=60)
        machine.wait_until_succeeds("journalctl _SYSTEMD_USER_UNIT=quickshell.service | grep 'Configuration Loaded'", timeout=60)
        machine.wait_until_succeeds("test -s /home/alice/.local/state/quickshell/colors.json", timeout=60)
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
        user("systemd-run --user --quiet uwsm app -- kitty --class isola-player")
        machine.wait_until_succeeds("pgrep -u alice -f class.isola-player", timeout=20)
        machine.sleep(4)
        windows = json.loads(user("hyprctl clients -j"))
        assert [w["workspace"]["id"] for w in windows if w["class"] == "isola-player"] == [14], windows
        assert json.loads(user("hyprctl activeworkspace -j"))["id"] != 14, "it took the focus"
        machine.send_key("meta_l-m")
        machine.sleep(2)
        assert json.loads(user("hyprctl activeworkspace -j"))["id"] == 14, "its key does not go there"
        machine.send_key("meta_l-m")
        machine.sleep(2)
        machine.succeed("pkill -u alice -f class.isola-player")

    with subtest("all of them open"):
        for n, target in enumerate(${builtins.toJSON targets}):
            user(f"qs ipc call {target} toggle")
            machine.sleep(3)
            machine.screenshot(f"2-{n}-{target}")
            user(f"qs ipc call {target} toggle")
            machine.sleep(1)

  '' + pkgs.lib.optionalString (part == "designs") ''
    with subtest("the designs, and one of the user's own"):
        user("mkdir -p ~/.config/isola/looks/plain; cp /etc/own-look.qml ~/.config/isola/looks/plain/Look.qml")
        user("systemctl --user restart quickshell")
        machine.sleep(6)
        for look in ["plain", "tiles", "glyphs", "village", "galaxy", "circus"]:
            user(f"~/.config/isola/scripts/bar-style.sh {look}")
            machine.sleep(3)
            machine.screenshot(f"2-{look}")
            for target in ["calendar", "quicksettings", "activity"]:
                user(f"qs ipc call {target} toggle")
                machine.sleep(2)
                machine.screenshot(f"2-{look}-{target}")
                user(f"qs ipc call {target} toggle")
                machine.sleep(1)

    import time
    def playing():
        return "isola-stage" in user("hyprctl layers")
    def plays(what):
        for _ in range(100):
            if playing():
                return
            time.sleep(0.1)
        raise Exception(f"nothing plays for {what}")
    def over():
        for _ in range(120):
            if not playing():
                return
            time.sleep(0.5)
        raise Exception("the act does not end")

    with subtest("windows are built and torn down"):
        for look in ["village", "galaxy", "circus"]:
            user(f"~/.config/isola/scripts/bar-style.sh {look}")
            machine.sleep(6)
            over()
            user("systemd-run --user --quiet --collect --unit=pane uwsm app -- kitty")
            plays(f"a window that opens ({look})")
            machine.sleep(1)
            machine.screenshot(f"3-{look}-opens")
            over()
            machine.succeed("pkill -u alice kitty")
            plays(f"a window that closes ({look})")
            machine.screenshot(f"3-{look}-closes")
            over()
            for n, act in enumerate(["switched 1", "noticed", "finished"]):
                user(f"qs ipc call stage {act}")
                plays(act)
                machine.sleep(1)
                machine.screenshot(f"3-{look}-{n}")
                over()
        # Switched off, nothing plays
        user("~/.config/isola/scripts/toggle-effects.sh off")
        machine.sleep(2)
        user("systemd-run --user --quiet --collect --unit=pane uwsm app -- kitty")
        machine.sleep(3)
        assert not playing(), "the effects are off, but something plays"
        machine.succeed("pkill -u alice kitty")
        log = machine.succeed("journalctl _UID=$(id -u alice) --no-pager | grep -E '((tiles|glyphs|village|galaxy|circus|stage|modules/Bar|modules/Stage|LookPage)[^ ]*\\.qml.*(Error|Unable|Cannot|loop)|Look [a-z]+:)' || true")
        assert log == "", log

  '' + pkgs.lib.optionalString (part == "islands") ''
    with subtest("the glass look"):
        user("~/.config/isola/scripts/surface-set.sh glass")
        user("systemd-run --user --quiet --unit=pane uwsm app -- kitty")
        machine.sleep(6)
        user("qs ipc call quicksettings toggle")
        machine.sleep(3)
        machine.screenshot("2-glass")
        assert "Isola Glass" in user("fc-list : family"), "the typeface of the glass look is missing"
        assert "qs-bar" in user("hyprctl layers"), "the shell is gone"
        # In milk what covers the screen is a sheet, quick settings as well
        assert "glass-sheet" in user("hyprctl layers"), "quick settings are no sheet"
        user("qs ipc call quicksettings toggle")
        machine.sleep(2)
        assert "glass-sheet" not in user("hyprctl layers"), "the sheet of the quick settings stays"
        machine.screenshot("2-glass-terminal")
        for target in ["shortcuts", "activity", "update", "wallpaper", "speedtest"]:
            user(f"qs ipc call {target} toggle")
            machine.sleep(3)
            machine.screenshot(f"2-glass-{target}")
            assert "glass-sheet" in user("hyprctl layers"), f"{target} did not open"
            machine.send_key("esc")
            machine.sleep(2)
            assert "glass-sheet" not in user("hyprctl layers"), f"Escape does not close {target}"
        assert "false" in user("qs ipc call shortcuts scene"), "a scene in the look of the islands"
        # The terminal is handed over to the plugin
        mode = user("cat ~/.local/state/theme/kitty-mode.conf")
        assert "background_opacity 0.30" in mode and "transparent_background_colors" in mode, mode
        assert user("cat ~/.local/state/theme/terminal-dyes").startswith("#"), "no colors for the cells"
        # Scenes: the sheets are on the layer of the bar, not windows of their own
        user("~/.config/isola/scripts/bar-style.sh scenes")
        machine.sleep(4)
        user("qs ipc call shortcuts toggle")
        machine.sleep(3)
        machine.screenshot("2-scenes-sheet")
        assert "true" in user("qs ipc call shortcuts scene"), "the sheet did not open as a scene"
        layers = user("hyprctl layers")
        assert "shortcuts" not in layers and "glass-sheet" not in layers, layers
        assert "background_opacity 0.30" not in user("cat ~/.local/state/theme/kitty-mode.conf"), "the terminal is still in milk"
        user("qs ipc call shortcuts toggle")
        machine.sleep(1)
        user("qs ipc call quicksettings toggle")
        machine.sleep(2)
        errors = user("hyprctl configerrors")
        assert errors.strip() in ("", "no errors"), errors
        # Without a shader that compiles the plugin falls back to its own glass
        log = machine.succeed("cat /run/user/$(id -u alice)/hypr/*/hyprland.log; journalctl _UID=$(id -u alice) --no-pager")
        assert "liquid glass shader failed" not in log, "the glass shader does not compile"
        broken = [l for l in log.splitlines() if ("scenes/" in l or "liquid/" in l)
                  and any(w in l for w in ("Error", "Unable to assign", "Cannot", "Binding loop"))]
        assert not broken, "\n".join(broken)
        user("qs ipc call quicksettings toggle")
        user("~/.config/isola/scripts/bar-style.sh glyphs")
        machine.sleep(3)
        machine.screenshot("2-glass-glyphs")
        # Scenes only exist in glass: on any other surface they are the plain islands
        user("~/.config/isola/scripts/bar-style.sh scenes")
        user("~/.config/isola/scripts/surface-set.sh blur")
        assert user("cat ~/.local/state/quickshell/bar-style").strip() == "pills"
        machine.succeed("pkill -u alice kitty")
        machine.sleep(2)

    def asking():
        return "auth-prompt" in user("hyprctl layers")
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
        user(f"~/.config/isola/scripts/wallpaper-set.sh {walls}/isola-pixel.webm")
        machine.wait_until_succeeds("systemctl --user -M alice@ is-active live-wallpaper.service", timeout=20)
        machine.sleep(4)
        assert live()["path"] == f"{walls}/isola-pixel.webm" and live()["playing"] == [True], live()
        user("grim /tmp/a.png"); machine.sleep(1); user("grim /tmp/b.png")
        machine.fail("cmp /tmp/a.png /tmp/b.png")
        machine.screenshot("4-live")
        assert colors() != before, "the palette did not follow"
        still = machine.succeed("cat /home/alice/.local/state/quickshell/wallpaper").strip()
        assert still.endswith("/stills/isola-pixel.webm.png"), still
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
        user(f"~/.config/isola/scripts/wallpaper-set.sh {walls}/isola-anime.jpg")
        machine.wait_until_fails("systemctl --user -M alice@ is-active live-wallpaper.service", timeout=10)
        machine.fail("systemctl --user -M alice@ is-failed live-wallpaper.service")
        assert user("cat ~/.local/state/quickshell/wallpaper").strip() == f"{walls}/isola-anime.jpg"
        machine.sleep(4)
        machine.screenshot("5-still")

    with subtest("still and live are one wallpaper"):
        def state():
            return [user(f"cat ~/.local/state/quickshell/{n}").strip() for n in ("wallpaper", "wallpaper-live")]
        script = "~/.config/isola/scripts/wallpaper-set.sh"
        user(f"{script} {walls}/isola-print.jpg live")
        machine.sleep(5)
        assert state() == [f"{walls}/isola-print.jpg", f"{walls}/isola-print.mp4"], state()
        machine.succeed("systemctl --user -M alice@ is-active live-wallpaper.service")
        machine.screenshot("6-print-live")
        # Two quick choices: the last one wins
        user(f"{script} {walls}/isola-print.mp4 & sleep 0.2; {script} {walls}/isola-print.jpg still; wait")
        machine.sleep(5)
        assert state() == [f"{walls}/isola-print.jpg", ""], state()
        machine.wait_until_fails("systemctl --user -M alice@ is-active live-wallpaper.service", timeout=10)

  '' + ''
    log = machine.succeed("journalctl _SYSTEMD_USER_UNIT=quickshell.service -o cat --no-pager | sed 's/\\x1b\\[[0-9;]*m//g'")
    print("\n".join(l for l in log.splitlines() if "WARN" in l or "ERROR" in l))
    for bad in ("is not a type", "is not defined", "Failed to load", "TypeError", "ReferenceError"):
        assert bad not in log, f"the shell logged: {bad}"
  '';
}
