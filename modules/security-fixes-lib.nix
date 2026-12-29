# Shared by security-fixes.nix (what the system uses) and
# scripts/security-fixes.py (search and trial builds), so a trial
# build is the very same derivation the system ends up with.
{ pkgs }:

let
  inherit (pkgs) lib;
  get = attr: lib.attrByPath (lib.splitString "." attr) null pkgs;
  plain = x: builtins.unsafeDiscardStringContext (toString x);

  # The upstream source of a fix, rebuilt with this system's fetchers. The
  # hash is pinned, so it does not matter where the entry came from.
  fetch = s:
    if s.fetcher == "git" then
      pkgs.fetchgit { inherit (s) url rev hash name fetchSubmodules; }
    else if s.fetcher == "zip" then
      pkgs.fetchzip { inherit (s) url hash name; }
    else
      pkgs.fetchurl { inherit (s) url hash name; };
in
rec {
  inherit get;

  # Fits the package as it is now? Otherwise nixpkgs moved on.
  fits = fix: attr:
    let r = builtins.tryEval ((get attr).version or null);
    in r.success && r.value == fix.version;

  # The fixed package. It keeps the old name on purpose, also with a newer
  # version inside: grafting rewrites store paths in place, so both names
  # must have the same length.
  patched = dir: fix: attr:
    let pkg = get attr;
    in pkg.overrideAttrs (old: {
      inherit (pkg) name;
      patches =
        lib.filter (p: !(lib.elem (p.name or (baseNameOf (toString p))) fix.dropPatches)) (old.patches or [ ])
        ++ map (p: dir + "/${p}") fix.patches;
    } // lib.optionalAttrs (fix.dropFlags or [ ] != [ ]) {
      configureFlags = lib.filter (f: !(lib.elem (plain f) fix.dropFlags)) (lib.toList (old.configureFlags or [ ]));
    } // lib.optionalAttrs (fix.src != null) {
      version = fix.to;
      src = fetch fix.src;
    });

  # What the script needs to know about a package
  describe = attr: v:
    let
      s = v.src or { };
      str = k: let x = s.${k} or null; in if x == null then null else plain x;
    in {
      inherit attr;
      inherit (v) name;
      pname = lib.getName v;
      version = lib.getVersion v;
      outputs = lib.genAttrs (v.outputs or [ "out" ]) (o: plain v.${o}.outPath);
      # Not built from source, but unpacked from the vendor's own build
      vendor = let from = lib.toList (v.meta.sourceProvenance or [ ]); in lib.any (p: !(p.isSource or true)) from;
      homepage = let h = v.meta.homepage or null; in if lib.isList h then lib.head (h ++ [ null ]) else h;
      src = {
        url = if s ? urls && s.urls != [ ] then plain (lib.head s.urls) else str "url";
        rev = str "rev";
        tag = str "tag";
        repo = str "gitRepoUrl";
        name = str "name";
        hash = str "outputHash";
        recursive = (s.outputHashMode or "flat") == "recursive";
        archive = s ? urls;
        fetchSubmodules = (s.fetchSubmodules or false) == true;
      };
      flags = map plain (lib.toList (v.configureFlags or [ ]));
      patches = map (p: { name = p.name or (baseNameOf (toString p)); path = plain p; }) (v.patches or [ ]);
    };

  # Every attribute that is one of the wanted packages, with its outputs that
  # are in the given closure (store paths, or just their names)
  installed = wanted: closure:
    let
      inst = lib.genAttrs closure (_: true);
      match = v:
        let n = lib.getName v; ver = lib.getVersion v;
        in lib.any (w: ver == w.version && (n == w.pname || lib.hasPrefix "${w.pname}-" n)) wanted;
      scan = prefix: set: lib.concatLists (lib.mapAttrsToList (n: v:
        let
          r = builtins.tryEval (
            if lib.isDerivation v && match v then
              let d = describe (prefix + n) v; in builtins.deepSeq d [ d ]
            else [ ]);
        in if r.success then r.value else [ ]) set);
      hit = d: d // { outputs = lib.filterAttrs (_: p: inst ? ${p} || inst ? ${builtins.substring 44 (-1) p}) d.outputs; };
    in map hit (scan "" pkgs ++ scan "pkgsi686Linux." pkgs.pkgsi686Linux);
}
