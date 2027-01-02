# HyprGlass - Apple-style Liquid Glass effect for transparent windows
# (https://github.com/hyprnux/hyprglass). Built against the Hyprland of the
# system's nixpkgs (home.nix passes pkgs.callPackage); the release
# must match that Hyprland (v1.3.0 targets 0.57.2 - see the plugin's
# release notes when bumping either side; a mismatched build loads but
# pauses itself).
#
# The glass looks are drawn by our own optics in ../liquid-glass: Milk.cpp (milk
# glass), Liquid.cpp (scenes, windows) and Crystal.cpp (terminals that hand over
# a material) with their shaders, hooked in by hyprglass.patch and crystal.patch.
# The first patch also stops the plugin from redrawing the whole screen whenever
# the shell changes a pixel.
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

  patches = [ ../liquid-glass/hyprglass.patch ../liquid-glass/crystal.patch ];
  postPatch = ''
    mkdir src/liquid
    cp ${../liquid-glass}/{*.cpp,*.hpp,*.frag,*.c,*.h,*.S,*.xml} src/liquid/
    # The driver compiles them at runtime, where an error only shows as a
    # notice and the classic glass: check them here
    for shader in src/liquid/*.frag; do glslangValidator -S frag "$shader"; done
    # and the passes that are the same file with a word defined
    variant() { sed "1a #define $2 1" "src/liquid/$1" | glslangValidator --stdin -S frag; }
    variant material.frag LIQUID_LAYER
    variant milk.frag FILM
    variant milk.frag TONE
    variant milk.frag BARE
    variant terminal.frag TONE
    variant terminal.frag MAP
    variant crystal.frag RANGE
    variant crystal.frag SMALL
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
