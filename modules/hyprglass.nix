# HyprGlass - Apple-style Liquid Glass effect for transparent windows
# (https://github.com/hyprnux/hyprglass). Built against the Hyprland of the
# system's nixpkgs (home.nix passes pkgs.callPackage); the release
# must match that Hyprland (v1.3.0 targets 0.57.2 - see the plugin's
# release notes when bumping either side; a mismatched build loads but
# pauses itself).
#
# The glass look is drawn by our own optics in ../liquid-glass: Liquid.cpp and
# its shaders, hooked in by hyprglass.patch. The patch also stops the plugin
# from redrawing the whole screen whenever the shell changes a pixel.
{ hyprlandPlugins, fetchFromGitHub, wayland-scanner, glslang }:

hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hyprglass";
  version = "1.3.0";

  src = fetchFromGitHub {
    owner = "hyprnux";
    repo = "hyprglass";
    rev = "v1.3.0";
    hash = "sha256-io8Tm/A4i+tY7ayospLF2LNRbu+k1BP/E/YE76xaXEs=";
  };

  patches = [ ../liquid-glass/hyprglass.patch ];
  postPatch = ''
    mkdir src/liquid
    cp ${../liquid-glass}/{Liquid.cpp,Liquid.hpp,*.frag} src/liquid/
    # The driver compiles them at runtime, where an error only shows as a
    # notice and the classic glass: check them here
    for shader in src/liquid/*.frag; do glslangValidator -S frag "$shader"; done
  '';

  # Generates the server header of its hyprglass_item_v1 protocol
  nativeBuildInputs = [ wayland-scanner glslang ];
  enableParallelBuilding = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib
    cp hyprglass.so $out/lib/libhyprglass.so
    runHook postInstall
  '';

  meta.description = "Liquid Glass inspired plugin for Hyprland";
}
