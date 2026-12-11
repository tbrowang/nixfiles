# Stylix: one base16 colour scheme + fonts + cursor, applied to GTK, Qt,
# niri borders, terminal, editors, etc. Change `base16Scheme` to re-theme everything.
# Browse schemes: ls $(nix build --print-out-paths nixpkgs#base16-schemes)/share/themes
{ inputs, ... }:
{
  flake.modules.nixos.theme =
    { pkgs, ... }:
    {
      # Also wires Stylix into Home Manager for every user.
      imports = [ inputs.stylix.nixosModules.stylix ];

      stylix = {
        enable = true;
        polarity = "dark";
        # nixpkgs-unstable is already 27.05 while stylix master still declares
        # 26.11, so the release check warns on every build. Re-enable once
        # stylix bumps its release.
        enableReleaseChecks = false;
        # Inlined from nixpkgs base16-schemes (catppuccin-mocha.yaml). Pointing at
        # the package makes Nix build it during evaluation (IFD), which breaks
        # `nix flake check --no-build` on a fresh store such as CI.
        base16Scheme = {
          system = "base16";
          name = "Catppuccin Mocha";
          author = "https://github.com/catppuccin/catppuccin";
          variant = "dark";
          palette = {
            base00 = "#1e1e2e"; # base
            base01 = "#313244"; # surface0
            base02 = "#45475a"; # surface1
            base03 = "#6c7086"; # overlay0
            base04 = "#a6adc8"; # subtext0
            base05 = "#cdd6f4"; # text
            base06 = "#f5e0dc"; # rosewater
            base07 = "#b4befe"; # lavender
            base08 = "#f38ba8"; # red
            base09 = "#fab387"; # peach
            base0A = "#f9e2af"; # yellow
            base0B = "#a6e3a1"; # green
            base0C = "#94e2d5"; # teal
            base0D = "#89b4fa"; # blue
            base0E = "#cba6f7"; # mauve
            base0F = "#f2cdcd"; # flamingo
          };
        };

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
