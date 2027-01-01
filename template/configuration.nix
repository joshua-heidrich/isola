{ pkgs, ... }:

{
  networking.hostName = "sukashi";
  time.timeZone = "UTC";                        # "Europe/Rome", ...
  i18n.defaultLocale = "en_US.UTF-8";
  services.xserver.xkb.layout = "us";           # login screen and desktop
  console.useXkbConfig = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 15;
  boot.loader.efi.canTouchEfiVariables = true;

  users.users.me = {                            # your user name, here and below
    isNormalUser = true;
    description = "Me";
    extraGroups = [ "wheel" "networkmanager" ];
    initialPassword = "sukashi";                  # change it with passwd
  };

  sukashi = {
    enable = true;
    user = "me";

    # weather = { city = "Rome"; latitude = 41.89; longitude = 12.48; };

    # An app with its own workspace, bar icon and key (SUPER + M)
    # apps.music = { workspace = 14; icon = "󰝚"; class = "io.bassi.Amberol"; command = "amberol"; key = "M"; };

    # ai.enable = true;         # needs nixpkgs.config.allowUnfree
    # chrome.enable = true;     # needs nixpkgs.config.allowUnfree
  };

  # Lets the update build security fixes that nixpkgs does not ship yet
  security.builtFixes.source = ./.;

  environment.systemPackages = with pkgs; [
    # your programs
  ];

  # The release of the first installation; do not change it later
  system.stateVersion = "27.05";
}
