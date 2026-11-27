# Noctalia: bar, app launcher, notifications, control center, lock screen, wallpapers.
# Settings below are defaults; anything changed in its settings UI is kept.
{ inputs, ... }:
{
  flake.modules.nixos.noctalia = {
    services.power-profiles-daemon.enable = true;
    services.upower.enable = true;
  };

  flake.modules.homeManager.noctalia =
    { lib, config, ... }:
    {
      imports = [ inputs.noctalia.homeModules.default ];

      programs.noctalia = {
        enable = true;
        settings = {
          bar.main = {
            start = [
              "control-center"
              "taskbar"
            ];
            center = [ "clock" ];
            end = [
              "tray"
              "volume"
              "network"
              "caffeine"
            ];
          };

          shell = {
            setup_wizard_enabled = false;
            # Password dialog for polkit (nixfiles-rebuild, 1Password, mounts…).
            polkit_agent = true;
            avatar_path = "${config.home.homeDirectory}/.face";
          };

          theme = {
            mode = lib.mkDefault "dark";
            source = lib.mkDefault "builtin";
            builtin = lib.mkDefault "Catppuccin";
          };

          dock.enabled = false;
          desktop_widgets.enabled = false;
          weather.enabled = true;

          # Desktop PC: dim then lock, but never suspend on its own.
          idle.behavior = {
            screen-off = {
              enabled = true;
              timeout = 600;
              action = "screen_off";
            };
            lock = {
              enabled = true;
              timeout = 900;
              action = "lock";
            };
            suspend.enabled = false;
          };
        };
      };
    };
}
