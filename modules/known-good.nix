# Known-good pin: an afternoon of rebuilds can push the last working
# generation out of the boot menu, and the garbage collection deletes old
# ones. So 15 minutes after every boot, a generation that was BOOTED (not
# merely switched to), reached the graphical target and has no failed units is
# recorded in its own profile, system-profiles/known-good. The boot loader
# lists that profile separately ("NixOS [known-good]"), with its own limit,
# and the GC never removes a profile's current generation - so the newest
# proven system always stays bootable. The last three are kept.
{ config, lib, pkgs, ... }:

{
  options.sukashi.knownGood.enable = lib.mkEnableOption "the known-good pin in the boot menu" // { default = true; };

  config = lib.mkIf (config.sukashi.enable && config.sukashi.knownGood.enable) {
    systemd.services.known-good = {
      description = "Pin the running generation as known-good";
      path = [ config.nix.package pkgs.coreutils pkgs.systemd ];
      serviceConfig.Type = "oneshot";
      script = ''
        set -eu
        cur=$(readlink -f /run/current-system)
        booted=$(readlink -f /run/booted-system)
        profile=/nix/var/nix/profiles/system-profiles/known-good
        if [ "$cur" != "$booted" ]; then
          echo "running system was switched to, not booted - not proven, skipping"; exit 0
        fi
        if ! systemctl is-active --quiet graphical.target; then
          echo "graphical.target not reached - skipping"; exit 0
        fi
        failed=$(systemctl --failed --no-legend --plain | wc -l)
        if [ "$failed" -ne 0 ]; then
          echo "$failed failed units - skipping"; systemctl --failed --no-legend --plain; exit 0
        fi
        if [ "$(readlink -f "$profile" 2>/dev/null || true)" = "$cur" ]; then
          echo "already pinned"; exit 0
        fi
        mkdir -p "$(dirname "$profile")"
        nix-env --profile "$profile" --set "$cur"
        nix-env --profile "$profile" --delete-generations +3
        # Write the boot entry now, not only with the next (maybe broken) rebuild
        "$cur/bin/switch-to-configuration" boot
        echo "pinned $cur"
      '';
    };
    systemd.timers.known-good = {
      wantedBy = [ "timers.target" ];
      timerConfig.OnBootSec = "15min";
    };
  };
}
