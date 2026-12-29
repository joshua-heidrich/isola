# HyprGlass - Apple-style Liquid Glass effect for transparent windows
# (https://github.com/hyprnux/hyprglass). Built against the Hyprland of the
# system's nixpkgs (home.nix passes pkgs.callPackage); the release
# must match that Hyprland (v1.3.0 targets 0.57.2 - see the plugin's
# release notes when bumping either side; a mismatched build loads but
# pauses itself).
{ hyprlandPlugins, fetchFromGitHub, wayland-scanner }:

hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hyprglass";
  version = "1.3.0";

  src = fetchFromGitHub {
    owner = "hyprnux";
    repo = "hyprglass";
    rev = "v1.3.0";
    hash = "sha256-io8Tm/A4i+tY7ayospLF2LNRbu+k1BP/E/YE76xaXEs=";
  };

  # Generates the server header of its hyprglass_item_v1 protocol
  nativeBuildInputs = [ wayland-scanner ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib
    cp hyprglass.so $out/lib/libhyprglass.so
    runHook postInstall
  '';

  meta.description = "Liquid Glass inspired plugin for Hyprland";
}
