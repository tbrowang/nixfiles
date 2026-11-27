# zsh + starship + modern CLI tools.
{
  flake.modules.homeManager.shell =
    { pkgs, ... }:
    {
      programs.zsh = {
        enable = true;
        autosuggestion.enable = true;
        syntaxHighlighting.enable = true;
        enableCompletion = true;
        history = {
          size = 50000;
          ignoreDups = true;
          share = true;
        };
        shellAliases = {
          ls = "eza --icons --group-directories-first";
          ll = "eza -l --icons --git --group-directories-first";
          la = "eza -la --icons --git --group-directories-first";
          cat = "bat --paging=never";
          rebuild = "nh os switch";
          update = "nh os switch --update";
        };
      };

      programs.starship.enable = true;
      programs.zoxide.enable = true; # `z <dir>`
      programs.fzf.enable = true; # Ctrl+R history, Ctrl+T files
      programs.eza.enable = true;
      programs.bat.enable = true;
      programs.btop.enable = true;
      programs.yazi.enable = true; # terminal file manager

      home.packages = with pkgs; [
        ripgrep
        fd
        jq
        yq-go
        tree
        dust
        duf
        httpie
        fastfetch
        tldr
      ];
    };
}
