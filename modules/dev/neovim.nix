# Neovim with the config from the Mac (assets/nvim: lazy.nvim + mason).
# ~/.config/nvim is a live link to the checkout, not a store copy, so edits and
# lazy-lock.json updates land in the repo straight away — no rebuild needed.
# Mason's prebuilt language servers run through nix-ld (see modules/system/nix.nix).
{
  flake.modules.homeManager.neovim =
    { config, pkgs, ... }:
    {
      # Plain package, not programs.neovim: that module writes its own
      # ~/.config/nvim/init.lua, which would clash with the linked config.
      home.sessionVariables = {
        EDITOR = "nvim";
        VISUAL = "nvim";
      };
      programs.zsh.shellAliases = {
        vi = "nvim";
        vim = "nvim";
      };

      # The Lua config owns the colourscheme.
      stylix.targets.neovim.enable = false;

      xdg.configFile."nvim".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixfiles/assets/nvim";

      # What plugins and mason expect to find (gcc, make, rg, fd, unzip,
      # node, go, cargo, python come from the coding/shell/base modules).
      home.packages = with pkgs; [
        neovim
        tree-sitter
        lua-language-server
        luarocks
        lua5_1
      ];
    };
}
