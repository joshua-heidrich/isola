# =============================================================================
# The login screen in a VM: boots to the greeter, a wrong password is refused,
# the right one lands in the session, logging out leads back - and a greeter
# that cannot start ends in the text login instead of a dead screen. The third
# scenario opens the GNOME fallback session, remembered from the last login.
#   nix build .#checks.x86_64-linux.greeter -L     (or greeter-fallback, -gnome)
# =============================================================================
{ pkgs, scenario ? "login" }:

let
  # Hyprland starts, the greeter in it does not
  testPkgs = if scenario == "fallback"
    then pkgs.extend (_: prev: { quickshell = prev.writeShellScriptBin "qs" "exit 1"; })
    else pkgs;
in
testPkgs.testers.runNixOSTest {
  name = "greeter-${scenario}";
  skipTypeCheck = true;
  enableOCR = true;

  nodes.machine = { pkgs, lib, ... }: {
    imports = [ ../modules/greeter.nix ];

    users.users.alice = { isNormalUser = true; description = "Alice"; password = "correct horse"; };
    programs.hyprland = { enable = true; withUWSM = true; };
    services.displayManager.defaultSession = "hyprland-uwsm";
    services.quickshellGreeter = { enable = true; lookOf = "alice"; };
    services.gnome.gnome-keyring.enable = true;
    services.desktopManager.gnome.enable = scenario == "gnome";
    systemd.tmpfiles.rules = lib.mkIf (scenario == "gnome") [
      "f /var/lib/greeter/last-login.json 0600 greeter greeter - {\"user\":\"alice\",\"session\":\"gnome\"}"
    ];
    environment.systemPackages = [ pkgs.kitty ];

    # A look to copy: light, so it cannot be mistaken for the default
    system.activationScripts.look = lib.stringAfter [ "users" ] ''
      dir=/home/alice/.local/state/quickshell
      mkdir -p $dir /home/alice/.config/hypr
      echo '{"bg":"#f9f9ff","text":"#191c20","textDim":"#44474e","accent":"#415f91","onAccent":"#ffffff"}' > $dir/colors.json
      echo 1.0 > $dir/display-scale
      cp ${../wallpapers + "/isola-print.jpg"} /home/alice/wall.jpg
      echo /home/alice/wall.jpg > $dir/wallpaper
      echo 'hl.on("hyprland.start", function() hl.exec_cmd("uwsm finalize"); hl.exec_cmd("kitty") end)' > /home/alice/.config/hypr/hyprland.lua
      chown -R alice:users /home/alice; chmod 700 /home/alice
    '';

    virtualisation = {
      memorySize = 4096;
      cores = 4;
      qemu.options = [ "-vga none -device virtio-gpu-pci,xres=1920,yres=1080" ];
    };
  };

  testScript = {
    fallback = ''
    machine.wait_for_unit("greetd.service")
    machine.wait_until_succeeds("pgrep -x tuigreet", timeout=40)
    machine.sleep(2)
    machine.screenshot("fallback")
    machine.send_chars("alice\n")
    machine.sleep(2)
    machine.send_chars("correct horse\n")
    machine.wait_until_succeeds("pgrep -u alice -f Hyprland", timeout=40)
  '';

    gnome = ''
    machine.wait_until_succeeds("grep ready /run/user/$(id -u greeter)/greeter.state", timeout=60)
    machine.sleep(3)
    machine.screenshot("greeter")
    machine.send_chars("correct horse\n")
    machine.wait_until_succeeds("pgrep -u alice gnome-shell", timeout=60)
    machine.wait_until_succeeds("systemctl --user -M alice@ is-active graphical-session.target", timeout=60)
    machine.sleep(5)
    machine.screenshot("gnome")
  '';

    login = ''
    state = "cat /run/user/$(id -u greeter)/greeter.state"

    machine.wait_for_unit("greetd.service")
    machine.wait_until_succeeds(f"{state} | grep ready", timeout=40)
    machine.sleep(3)
    machine.screenshot("1-greeter")
    machine.succeed("test $(stat -c %a /var/lib/greeter-look) = 2750")
    machine.fail("su greeter -s /bin/sh -c 'ls /home/alice'")

    with subtest("a wrong password is refused"):
        machine.send_chars("wrong\n")
        # greetd needs a moment after a refusal: what is sent before that is refused as well
        machine.wait_until_succeeds("journalctl -b | grep 'greetd response.*AUTH_ERR'", timeout=40)
        machine.sleep(5)
        machine.screenshot("2-refused")
        machine.fail("pgrep -u alice -f Hyprland")

    with subtest("the right one opens the session"):
        machine.send_chars("correct horse\n")
        machine.wait_until_succeeds("pgrep -u alice kitty", timeout=40)
        machine.sleep(2)
        machine.screenshot("3-session")
        machine.fail("pgrep -u greeter -f Hyprland")
        machine.succeed("systemctl --user -M alice@ is-active graphical-session.target")
        machine.succeed("pgrep -u alice -f gnome-keyring-daemon")
        machine.succeed("grep hyprland-uwsm /var/lib/greeter/last-login.json")
        print(machine.succeed("loginctl; tr '\\0' '\\n' < /proc/$(pgrep -u alice kitty | head -1)/environ | grep -E 'XDG|DESKTOP' | sort"))

    with subtest("a changed look reaches the login screen"):
        machine.succeed("su alice -c 'echo light > ~/.local/state/quickshell/color-scheme'")
        machine.wait_until_succeeds("grep light /var/lib/greeter-look/color-scheme", timeout=20)

    with subtest("logging out leads back"):
        machine.succeed("systemd-run --user -M alice@ /run/current-system/sw/bin/uwsm stop")
        machine.wait_until_fails("pgrep -u alice kitty", timeout=40)
        machine.wait_until_succeeds(f"{state} | grep ready", timeout=40)
        machine.sleep(3)
        machine.screenshot("4-back")
        print(machine.succeed("journalctl -b -t greeter --no-pager | grep -iE 'warn|error' | grep -v 'hyprland-toplevel' | cut -c1-200 | tail -40 || true"))
  '';
  }.${scenario};
}
