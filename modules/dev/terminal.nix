{
  flake.modules.homeManager.terminal = {
    programs.ghostty = {
      enable = true;
      enableZshIntegration = true;
      settings = {
        window-padding-x = 8;
        window-padding-y = 8;
        window-decoration = false;
        confirm-close-surface = false;
        copy-on-select = "clipboard";
      };
    };
  };
}
