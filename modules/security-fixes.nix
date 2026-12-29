# Security fixes that nixos-unstable does not have yet, built here.
#
# security-fixes.json is written by the update (scripts/
# security-fixes.py): for every installed package with an open CVE of high
# or critical severity it looks for a newer version in nixpkgs staging or an
# upstream fix, builds it as a trial and records it here with pinned hashes
# (patches lie in patches/), both in the flake of the system (/etc/nixos). This module grafts them into the finished
# system with system.replaceDependencies: only the fixed package is built,
# and every store path that refers to the old one is rewritten to point at
# the new build, instead of rebuilding all its dependants.
#
# Every update starts over from an empty list, so an entry disappears as
# soon as nixpkgs has the fix. An entry that no longer fits (nixpkgs was
# updated by hand) is skipped with a warning.
#
# Only covers what is in the system closure (NixOS and home-manager
# packages). Flatpaks and browsers that bundle their own copy are not
# affected by this and update on their own.
{ config, lib, pkgs, ... }:

let
  cfg = config.security.builtFixes;
  fixLib = import ./security-fixes-lib.nix { inherit pkgs; };
  list = cfg.source + "/security-fixes.json";
  fixes = lib.optionals (cfg.enable && cfg.source != null && lib.pathExists list) (lib.importJSON list).fixes;
  fits = fix: lib.all (fixLib.fits fix) (lib.attrNames fix.attrs);
  active = lib.filter fits fixes;

  # One replacement per installed output (ffmpeg: lib, data)
  graft = fix: lib.concatLists (lib.mapAttrsToList (attr: outputs:
    let new = fixLib.patched cfg.source fix attr;
    in map (o: { oldDependency = (fixLib.get attr).${o}; newDependency = new.${o}; }) outputs) fix.attrs);
in
{
  options.security.builtFixes = {
    # Off for the plain system that security-fixes.py scans before it looks
    # for fixes
    enable = lib.mkEnableOption "the fixes in security-fixes.json" // { default = true; };
    source = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = lib.literalExpression "./.";
      description = "Directory of the system's flake, where the update keeps security-fixes.json and patches/.";
    };
  };

  config = {
    system.replaceDependencies.replacements = lib.concatMap graft active;

    # What this system really carries: the security scan reads it, because a
    # grafted package keeps its old name and version
    environment.etc."security-fixes.json".text = builtins.toJSON { fixes = active; };

    # For the trial builds of security-fixes.py, and both CVE scans
    environment.etc."isola/security-fixes-lib.nix".source = ./security-fixes-lib.nix;
    environment.etc."isola/vulnix-whitelist.toml".source = ../config/vulnix-whitelist.toml;

    warnings = map (fix:
      "security-fixes.json: the fix for ${fix.package} ${fix.version} does not fit this nixpkgs anymore and is skipped; the next system update sorts it out.")
      (lib.subtractLists active fixes);
  };
}
