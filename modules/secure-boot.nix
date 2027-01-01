# =============================================================================
# Secure Boot (sukashi.secureBoot.enable) via lanzaboote. The boot manager stays
# systemd-boot; lanzaboote replaces the NixOS installer that copies UNSIGNED
# kernels to the ESP: per generation it builds one image (kernel + initrd +
# command line) and signs it, and systemd-boot itself, with the machine's own
# keys from /var/lib/sbctl. Signing initrd and command line too is the point -
# otherwise `init=/bin/sh` on the unencrypted ESP defeats the whole chain.
#
# The keys have to exist before the first rebuild with it, and the firmware has
# to learn them: docs/secure-boot.md.
# =============================================================================
{ lanzaboote }:
{ config, lib, pkgs, ... }:

let
  lzbt = lanzaboote.packages.${pkgs.stdenv.hostPlatform.system}.lzbt;

  # lzbt only installs /nix/var/nix/profiles/system-N-link (named profiles
  # such as system-profiles/known-good are not supported) and keeps the
  # newest `--configuration-limit`. This wrapper keeps the known-good pin
  # (known-good.nix) in the boot menu: it applies the limit itself, then
  # appends the pinned generations under generation numbers just below the
  # oldest kept one, so they sort last and never become the default entry.
  # Anything but `install` is passed through untouched.
  lzbtKnownGood = pkgs.writeShellApplication {
    name = "lzbt";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      real=${lzbt}/bin/lzbt
      case " $* " in *" install "*) ;; *) exec "$real" "$@" ;; esac

      args=(); links=(); limit=0
      while [ $# -gt 0 ]; do
        case "$1" in
          --configuration-limit) limit=$2; args+=("$1" 0); shift 2 ;;
          /nix/var/nix/profiles/system-*-link) links+=("$1"); shift ;;
          *) args+=("$1"); shift ;;
        esac
      done

      # Newest `limit` generations, oldest first
      mapfile -t links < <(printf '%s\n' "''${links[@]}" | sort -t- -k2,2n)
      if [ "$limit" -gt 0 ] && [ "''${#links[@]}" -gt "$limit" ]; then
        links=("''${links[@]: -$limit}")
      fi

      # Pinned systems that are not among them anyway (newest pin first)
      declare -A have=()
      for l in "''${links[@]}"; do have["$(readlink -f "$l")"]=1; done
      pins=()
      while IFS= read -r p; do
        t=$(readlink -f "$p")
        [ -e "$t/boot.json" ] || continue
        [ -n "''${have[$t]:-}" ] && continue
        have["$t"]=1
        pins+=("$t")
      done < <(find /nix/var/nix/profiles/system-profiles -maxdepth 1 -name 'known-good-*-link' 2>/dev/null | sort -t- -k4,4nr)   # ...system-profiles/known-good-N-link: N is field 4

      if [ "''${#pins[@]}" -gt 0 ] && [ "''${#links[@]}" -gt 0 ]; then
        oldest=$(basename "''${links[0]}" | cut -d- -f2)
        dir=$(mktemp -d /run/lzbt-known-good.XXXXXX)
        n=$((oldest - 1))
        for t in "''${pins[@]}"; do
          [ "$n" -ge 1 ] || break      # fresh install: no room below generation 1
          ln -s "$t" "$dir/system-$n-link"
          links=("$dir/system-$n-link" "''${links[@]}")
          echo "lzbt: known-good pin $t as generation $n" >&2
          n=$((n - 1))
        done
      fi

      exec "$real" "''${args[@]}" "''${links[@]}"
    '';
  };
in
{
  options.sukashi.secureBoot.enable = lib.mkEnableOption
    "signed boot images for Secure Boot. Create the keys first, see docs/secure-boot.md";

  config = lib.mkIf (config.sukashi.enable && config.sukashi.secureBoot.enable) {
    # lanzaboote installs systemd-boot itself. Its limit for the boot menu is
    # still boot.loader.systemd-boot.configurationLimit.
    boot.loader.systemd-boot.enable = lib.mkForce false;
    boot.lanzaboote = {
      enable = true;
      pkiBundle = lib.mkDefault "/var/lib/sbctl";
      package = if config.sukashi.knownGood.enable then lzbtKnownGood else lzbt;
    };
    environment.systemPackages = [ pkgs.sbctl ]; # keys, `sbctl status`, `sbctl verify`
  };
}
