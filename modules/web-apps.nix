# Web apps (sukashi.webApps) as Chrome app windows (`--app=<url>`: no tabs, no
# address bar), each with an entry in the launcher, webapp-<name>.desktop.
# StartupWMClass ties the running window to its entry. The shortcuts are in
# home.nix with the other binds.
{ lib, sukashi, ... }:

let
  isFile = icon: lib.hasPrefix "/" (toString icon);
  # hicolor sorts by size; a vector image goes to scalable
  iconPath = name: icon:
    if lib.hasSuffix ".svg" (toString icon) then "icons/hicolor/scalable/apps/webapp-${name}.svg"
    else "icons/hicolor/512x512/apps/webapp-${name}.png";
in
{
  xdg.desktopEntries = lib.mapAttrs' (name: a: lib.nameValuePair "webapp-${name}" {
    name = a.label;
    inherit (a) genericName categories;
    icon = if isFile a.icon then "webapp-${name}" else a.icon;
    comment = "${a.label} as a Chrome app window";
    exec = "google-chrome-stable --app=${lib.replaceStrings [ "%" ] [ "%%" ] a.url}";
    settings.StartupWMClass = a.class;
  }) sukashi.webApps;

  xdg.dataFile = lib.mapAttrs' (name: a: lib.nameValuePair (iconPath name a.icon) { source = a.icon; })
    (lib.filterAttrs (_: a: isFile a.icon) sukashi.webApps);
}
