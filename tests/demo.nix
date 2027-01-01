# The machine behind `nix run .#demo`: Sukashi as it comes, in a VM.
{ lib, modulesPath, ... }:

{
  imports = [ "${modulesPath}/virtualisation/qemu-vm.nix" ];

  networking.hostName = "sukashi";
  system.stateVersion = "27.05";
  users.users.demo = {
    isNormalUser = true;
    description = "Demo";
    password = "demo";
    extraGroups = [ "wheel" "networkmanager" ];
  };

  sukashi = { enable = true; user = "demo"; monitorMode = "preferred"; };

  virtualisation = {
    memorySize = 4096;
    cores = 4;
    diskSize = 8192;
    qemu.options = [ "-vga none" "-device virtio-vga-gl" "-display gtk,gl=on" ];
  };
  # Nothing to install a boot loader on
  boot.loader.grub.enable = lib.mkForce false;
}
