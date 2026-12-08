# git + jj + GitHub CLI. Identity comes from nixfiles.fullName; set the
# email below (kept out of the repo by default).
{ config, ... }:
let
  fullName = config.nixfiles.fullName;
in
{
  flake.modules.homeManager.git =
    { pkgs, ... }:
    {
      programs.git = {
        enable = true;
        lfs.enable = true;
        settings = {
          user.name = fullName;
          user.email = "contact@tbrowang.fr";
          init.defaultBranch = "main";
          pull.rebase = true;
          push.autoSetupRemote = true;
          rerere.enabled = true;
          credential.helper = "${pkgs.gh}/bin/gh auth git-credential";
        };
        ignores = [
          ".direnv"
          ".DS_Store"
          "result"
        ];
      };

      programs.delta = {
        enable = true;
        enableGitIntegration = true;
      };

      programs.jujutsu = {
        enable = true;
        settings = {
          user.name = fullName;
          user.email = "contact@tbrowang.fr";
          ui.default-command = "log";
        };
      };

      programs.gh.enable = true;
      programs.lazygit.enable = true;
    };
}
