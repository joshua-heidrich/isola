# Root half of the update button in the quick settings (SOFTWARE UPDATE).
#
# The shell runs scripts/system-update.py as a transient user unit:
# it updates flake.lock as the user, then starts this unit. Starting a
# system unit is a polkit action (auth_admin_keep), so the password prompt
# comes from Quickshell's polkit agent - nothing here is password-less.
# The unit builds the flake as the owner of /etc/nixos (through the nix
# daemon, with live progress for the shell): libgit2 refuses a repository
# owned by another user when it runs as root (sudo only gets through via
# SUDO_UID), and evaluating the config needs no privileges anyway. Root
# then makes the result the boot default the same way `nixos-rebuild boot`
# does and updates the system flatpaks. The user side then commits and pushes
# flake.lock; a reboot finishes the update.
#
# The script runs from its store copy, so editing the dotfile cannot change
# what root executes until the next rebuild. Progress and the result land
# in /run/system-update/status.json (world-readable, kept after the run).
{ config, lib, pkgs, ... }:

{
  systemd.services.system-update = lib.mkIf config.sukashi.enable {
    description = "Build and install the updated system (quick settings)";
    path = [ config.nix.package pkgs.git pkgs.flatpak pkgs.coreutils pkgs.systemd ];
    # For the root-side tools (nix-env, flatpak); the build gets the owner's
    environment.HOME = "/root";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 ${../scripts/system-update.py} install";
      RuntimeDirectory = "system-update";
      RuntimeDirectoryMode = "0755";
      RuntimeDirectoryPreserve = "yes";
      # A cache miss can mean compiling for a long time
      TimeoutStartSec = "infinity";
    };
  };
}
