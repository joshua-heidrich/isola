# Zen Browser in the look of the desktop (sukashi.zen.enable): Zen's own Linux
# transparency plus config/zen/userChrome.css, which paints the browser's
# interface with the palette of the wallpaper as translucent as the terminals.
# hyprglass draws its glass behind it and text stays crisp, unlike with an
# opacity rule of the compositor, which fades the text too. Web pages keep
# their own backgrounds.
#
# Zen itself is not part of Sukashi: it comes from github:0xc000022070/
# zen-browser-flake, so that the system's own lock file decides how old the
# browser is.
{ config, lib, options, sukashi, ... }:

let
  hasZen = options.programs ? zen-browser;
in
{
  config = lib.mkIf sukashi.zen.enable ({
    assertions = [{
      assertion = hasZen;
      message = "sukashi.zen.enable needs Zen's Home Manager module: import zen-browser.homeModules.beta from github:0xc000022070/zen-browser-flake.";
    }];

    # Zen reads its colors only at start: this writes them after every change
    # of the palette, and restarts a running Zen
    xdg.configFile."isola/theme.d/zen".source =
      config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/isola/scripts/theme-zen.sh";
  } // lib.optionalAttrs hasZen {
    programs.zen-browser = {
      enable = lib.mkDefault true;
      profiles.${sukashi.zen.profile} = {
        settings = lib.mapAttrs (_: lib.mkDefault) {
          "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
          # The window background is transparent and the space gradient's
          # opacity slider works
          "zen.widget.linux.transparency" = true;
          "browser.tabs.allow_transparent_browser" = true;
          # Dark and light with the system (portal)
          "zen.view.window.scheme" = 2;
          "zen.theme.use-system-colors" = false;
          # Accent until zen-colors.css overrides it
          "zen.theme.accent-color" = "#7aa2f7";
          # The restart after a new palette brings the session back
          "browser.startup.page" = 3;
          "browser.sessionstore.resume_from_crash" = true;
        };
        # An @import only counts before every rule, and needs the full path
        userChrome = lib.mkBefore ''
          @import url("file://${config.home.homeDirectory}/.local/state/theme/zen-colors.css");
          ${builtins.readFile ../config/zen/userChrome.css}
        '';
      };
    };
  });
}
