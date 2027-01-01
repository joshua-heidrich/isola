# Secure Boot

With `sukashi.secureBoot.enable`, [lanzaboote](https://github.com/nix-community/lanzaboote)
signs one image per generation (kernel, initrd and command line) plus
systemd-boot with the machine's own keys in `/var/lib/sbctl`. The boot menu
and the known-good pin work as before: pinned systems have the lowest
generation numbers, at the bottom of the menu.

It needs UEFI and systemd-boot.

## Setup

1. `sudo nix run nixpkgs#sbctl -- create-keys`. The installer needs the keys,
   so this comes before the first rebuild with the option.
2. Set `sukashi.secureBoot.enable = true;`, `sudo nixos-rebuild boot`, reboot
   with Secure Boot still off. Then `sudo sbctl verify`: every file under
   `/boot/EFI` must be signed.
3. In the firmware setup, reset Secure Boot to *Setup Mode* or delete the
   platform keys. Do not enable Secure Boot yet. Boot NixOS.
4. `sudo sbctl enroll-keys --microsoft`. Keep the Microsoft keys: the option
   ROMs of graphics cards and NVMe drives are signed with them. Reboot into
   the firmware and enable Secure Boot. `bootctl status` then says
   `Secure Boot: enabled (user)`.

## Recovery

If nothing boots, disable Secure Boot in the firmware: the signed images boot
without it too. Losing the keys in `/var/lib/sbctl` only means creating and
enrolling new ones.
