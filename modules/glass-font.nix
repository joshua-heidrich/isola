# "Isola Glass", the typeface of the glass look: the letters of JetBrains Mono
# with signs of our own, drawn by ../liquid-glass/font.py
{ runCommand, python3, nerd-fonts }:

runCommand "isola-glass-font" {
  nativeBuildInputs = [ (python3.withPackages (p: [ p.fonttools p.shapely p.skia-pathops ])) ];
  meta.description = "Typeface of Isola's glass look";
} ''
  python3 ${../liquid-glass/font.py} ${nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono $out/share/fonts/truetype
''
