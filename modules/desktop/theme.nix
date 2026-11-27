# Stylix: one base16 colour scheme + fonts + cursor, applied to GTK, Qt,
# niri borders, terminal, editors, etc. Change `scheme` to re-theme everything.
# Browse schemes: ls $(nix build --print-out-paths nixpkgs#base16-schemes)/share/themes
{ inputs, ... }:
{
  flake.modules.nixos.theme =
    { pkgs, ... }:
    let
      scheme = "catppuccin-mocha";
    in
    {
      # Also wires Stylix into Home Manager for every user.
      imports = [ inputs.stylix.nixosModules.stylix ];

      stylix = {
        enable = true;
        polarity = "dark";
        base16Scheme = "${pkgs.base16-schemes}/share/themes/${scheme}.yaml";

        cursor = {
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Classic";
          size = 24;
        };

        fonts = {
          monospace = {
            package = pkgs.nerd-fonts.jetbrains-mono;
            name = "JetBrainsMono Nerd Font";
          };
          sansSerif = {
            package = pkgs.inter;
            name = "Inter";
          };
          serif = {
            package = pkgs.noto-fonts;
            name = "Noto Serif";
          };
          emoji = {
            package = pkgs.noto-fonts-color-emoji;
            name = "Noto Color Emoji";
          };
          sizes = {
            applications = 11;
            desktop = 11;
            terminal = 12;
          };
        };
      };

      fonts.packages = with pkgs; [
        noto-fonts-cjk-sans
        nerd-fonts.symbols-only
      ];
    };

  flake.modules.homeManager.theme =
    { pkgs, ... }:
    {
      gtk.iconTheme = {
        package = pkgs.papirus-icon-theme;
        name = "Papirus-Dark";
      };
      dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
    };
}
