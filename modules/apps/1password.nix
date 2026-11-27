# 1Password desktop app + `op` CLI + SSH agent + browser extension integration.
# After first login: Settings → Developer → "Use the SSH agent" and
# "Integrate with 1Password CLI"; Settings → General → "Start at login" is
# handled by niri below.
{ config, ... }:
let
  username = config.nixfiles.username;
in
{
  flake.modules.nixos."1password" = {
    programs._1password.enable = true;
    programs._1password-gui = {
      enable = true;
      # Lets the CLI / system auth prompts unlock with your account password.
      polkitPolicyOwners = [ username ];
    };

    # The browser extension only talks to the app from browsers it trusts.
    # Helium is Chromium-based but not on the built-in list.
    environment.etc."1password/custom_allowed_browsers" = {
      text = ''
        helium
      '';
      mode = "0755";
    };
  };

  flake.modules.homeManager."1password" = {
    # Use 1Password as the SSH agent (keys stay in the vault).
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      matchBlocks."*".identityAgent = "~/.1password/agent.sock";
    };
    home.sessionVariables.SSH_AUTH_SOCK = "$HOME/.1password/agent.sock";

    # Start in the tray so the SSH agent and browser unlock are available.
    programs.niri.settings.spawn-at-startup = [
      {
        command = [
          "1password"
          "--silent"
        ];
      }
    ];
  };
}
