#!/usr/bin/env bash
# Compiles the shaders of this directory; run it after changing one.
#   nix shell nixpkgs#qt6.qtshadertools -c shell/liquid/build.sh
cd "$(dirname "$0")" && for f in *.frag; do qsb --glsl "300 es,330" -o "$f.qsb" "$f"; done
