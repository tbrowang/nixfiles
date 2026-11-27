# Vicinae: Raycast-style launcher (apps, calculator, emoji, files, extensions).
# From nixpkgs, so it is prebuilt by Hydra (same choice as neolectron/nixfiles).
# Mod+Space toggles it (see niri.nix).
{
  flake.modules.homeManager.vicinae = {
    programs.vicinae = {
      enable = true;
      # Keep settings.json writable: Vicinae saves GUI changes there.
      mutableSettings = true;
      systemd = {
        enable = true;
        autoStart = true;
      };
      settings.telemetry.system_info = false;
    };

    systemd.user.services.vicinae.Service.Environment = [ "USE_LAYER_SHELL=1" ];
  };
}
