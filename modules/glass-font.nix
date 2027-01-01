# "Sukashi Glass", the typeface of the glass look: the letters of JetBrains Mono
# with signs of our own, drawn by ../liquid-glass/font.py
{ runCommand, python3, nerd-fonts }:

runCommand "sukashi-glass-font" {
  nativeBuildInputs = [ (python3.withPackages (p: [ p.fonttools p.shapely p.skia-pathops ])) ];
  meta.description = "Typeface of Sukashi's glass look";
} ''
  python3 ${../liquid-glass/font.py} ${nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono $out/share/fonts/truetype
''
