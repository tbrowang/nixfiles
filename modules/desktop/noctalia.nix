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
              "ducking"
              "vpn"
              "tray"
              "volume"
              "network"
              "caffeine"
            ];
          };

          # Music ducking toggle, from Vincent-HD/.nixfiles modules/noctalia. Left click
          # toggles, right click forces it off; `easyeffects-ducking` (easyeffects.nix)
          # updates the glyph, which Noctalia keeps in its state-dir settings.toml.
          widget.ducking = {
            type = "custom_button";
            glyph = "music-down";
            tooltip = "Duck music when someone talks";
            actions = {
              left = "exec ${config.home.profileDirectory}/bin/easyeffects-ducking toggle";
              right = "exec ${config.home.profileDirectory}/bin/easyeffects-ducking off";
            };
          };

          # Work VPN toggle (`vpn-toggle`, wireguard.nix); the script updates the glyph.
          widget.vpn = {
            type = "custom_button";
            glyph = "shield-off";
            tooltip = "Work VPN";
            actions.left = "exec ${config.home.profileDirectory}/bin/vpn-toggle toggle";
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

          # niri's own screenshot toast; the clickable one from
          # screenshot-edit-prompt (niri.nix) replaces it.
          notification = {
            filter_order = [ "niri-screenshot" ];
            filter.niri-screenshot = {
              enabled = true;
              match = "niri";
              match_content = "^Screenshot captured$";
              show_toast = false;
              save_history = false;
              play_sound = false;
            };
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
