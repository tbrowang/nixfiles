# niri: scrollable-tiling Wayland compositor.
# NixOS half: compositor, portals, login screen. Home Manager half: settings + keybinds.
{ inputs, config, ... }:
let
  username = config.nixfiles.username;
in
{
  flake.modules.nixos.niri =
    { pkgs, lib, ... }:
    {
      # Also injects niri-flake's Home Manager module, so the HM half can
      # use programs.niri.settings.
      imports = [ inputs.niri.nixosModules.niri ];

      programs.niri.enable = true;
      programs.niri.package = pkgs.niri;

      # Noctalia shows the polkit dialog. niri-flake's KDE agent registers first
      # and crashes on the Stylix Qt theme (missing QML module "kvantum").
      systemd.user.services.niri-flake-polkit.enable = false;

      xdg.portal = {
        enable = true;
        extraPortals = [
          pkgs.xdg-desktop-portal-gtk
          pkgs.xdg-desktop-portal-gnome # screencast / screenshot
        ];
        config.niri.default = [
          "gnome"
          "gtk"
        ];
      };

      # Secrets / keyring (Helium, gh, git-credential-libsecret…)
      services.gnome.gnome-keyring.enable = true;
      security.pam.services.greetd.enableGnomeKeyring = true;
      programs.seahorse.enable = true;

      # Electron / Chromium apps on Wayland
      environment.sessionVariables.NIXOS_OZONE_WL = "1";

      # Login screen: tuigreet, then niri.
      services.greetd = {
        enable = true;
        settings.default_session = {
          command = "${lib.getExe pkgs.tuigreet} --time --remember --asterisks --cmd niri-session";
          user = "greeter";
        };
      };
      # Keep boot messages from printing over tuigreet (NixOS wiki, greetd).
      systemd.services.greetd.serviceConfig = {
        Type = "idle";
        StandardInput = "tty";
        StandardOutput = "tty";
        StandardError = "journal";
        TTYReset = true;
        TTYVHangup = true;
        TTYVTDisallocate = true;
      };

      environment.systemPackages = with pkgs; [
        xwayland-satellite # X11 apps (Steam, some Electron apps)
        wl-clipboard
        brightnessctl
        playerctl
      ];
    };

  flake.modules.homeManager.niri =
    { pkgs, lib, ... }:
    let
      noctalia = args: {
        action.spawn = [
          "noctalia"
          "msg"
        ]
        ++ args;
      };
      terminal = lib.getExe pkgs.ghostty;
      # After any niri screenshot, show a preview toast in place of niri's own
      # (hidden in noctalia.nix); clicking it opens the file in Satty (Enter
      # saves over it, copies and closes). Ignored toasts just expire.
      screenshot-edit-prompt = pkgs.writeShellApplication {
        name = "screenshot-edit-prompt";
        runtimeInputs = with pkgs; [
          coreutils
          jq
          libnotify
          niri
          satty
          wl-clipboard
        ];
        text = ''
          prompt() {
            local shot=$1 action
            # "default" is the click-anywhere action, so no button is drawn.
            action=$(notify-send --app-name=Screenshot \
              --hint=string:image-path:"$shot" \
              --expire-time=6000 --action=default=Edit --wait \
              "Screenshot captured" "Copied · click to edit") || return 0
            [[ $action == default ]] || return 0
            satty --filename "$shot" \
              --output-filename "$shot" \
              --copy-command wl-copy \
              --initial-tool arrow \
              --actions-on-enter save-to-clipboard,save-to-file,exit \
              --actions-on-escape exit
          }

          # path is null when a shot only went to the clipboard; skip those.
          niri msg --json event-stream \
            | jq --unbuffered -r '.ScreenshotCaptured.path // empty' \
            | while read -r shot; do
                prompt "$shot" &
              done
        '';
      };
    in
    {
      systemd.user.services.screenshot-edit-prompt = {
        Unit = {
          Description = "Offer to edit niri screenshots in Satty";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = lib.getExe screenshot-edit-prompt;
          Restart = "on-failure";
          RestartSec = 2;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

      programs.niri.settings = {
        prefer-no-csd = true;
        hotkey-overlay.skip-at-startup = true;
        screenshot-path = "~/Pictures/Screenshots/%Y-%m-%d_%H-%M-%S.png";

        xwayland-satellite.path = lib.getExe pkgs.xwayland-satellite;

        spawn-at-startup = [ { command = [ "noctalia" ]; } ];

        environment.NIXOS_OZONE_WL = "1";

        # Monitors: run `niri msg outputs` on the PC, then e.g.
        # outputs."DP-1" = { mode = { width = 2560; height = 1440; refresh = 165.0; }; scale = 1.0; };

        input = {
          keyboard = {
            numlock = true;
            xkb = {
              layout = "us";
              variant = "altgr-intl";
              options = "caps:escape";
            };
          };
          mouse.accel-profile = "flat";
          focus-follows-mouse.enable = false;
        };

        gestures.hot-corners.enable = false;

        layout = {
          gaps = 8;
          center-focused-column = "never";
          border.enable = true; # colours come from Stylix
          border.width = 2;
          focus-ring.enable = false;
          preset-column-widths = [
            { proportion = 1.0 / 3.0; }
            { proportion = 1.0 / 2.0; }
            { proportion = 2.0 / 3.0; }
            { proportion = 1.0; }
          ];
          default-column-width.proportion = 1.0 / 2.0;
        };

        window-rules = [
          {
            geometry-corner-radius =
              let
                r = 6.0;
              in
              {
                top-left = r;
                top-right = r;
                bottom-left = r;
                bottom-right = r;
              };
            clip-to-geometry = true;
          }
          {
            matches = [ { title = "^Picture.in.[Pp]icture$"; } ];
            open-floating = true;
          }
          {
            matches = [ { app-id = "^com\\.saivert\\.pwvucontrol$"; } ];
            open-floating = true;
          }
          # TopTracker's activity prompt opens tiled otherwise.
          {
            matches = [ { app-id = "^TopTracker$"; } ];
            open-floating = true;
          }
          {
            matches = [ { app-id = "^com\\.gabm\\.satty$"; } ];
            open-floating = true;
          }
        ];

        binds = {
          # Apps
          "Mod+Return".action.spawn = terminal;
          "Mod+Space" = {
            repeat = false;
            action.spawn = [
              "vicinae"
              "toggle"
            ];
          };
          "Mod+V" = noctalia [
            "panel-toggle"
            "clipboard"
          ];
          "Mod+Escape" = noctalia [
            "panel-toggle"
            "session"
          ];
          "Mod+Comma" = noctalia [ "settings-toggle" ];
          "Mod+N" = noctalia [
            "panel-toggle"
            "control-center"
          ];
          "Mod+Alt+L" = noctalia [ "lock" ];
          "Mod+Shift+Slash".action.show-hotkey-overlay = [ ];

          # Windows
          "Mod+Q".action.close-window = [ ];
          "Mod+F".action.maximize-column = [ ];
          "Mod+Shift+F".action.fullscreen-window = [ ];
          "Mod+R".action.switch-preset-column-width = [ ];
          "Mod+C".action.center-column = [ ];
          "Mod+Minus".action.set-column-width = "-10%";
          "Mod+Equal".action.set-column-width = "+10%";
          "Mod+W".action.toggle-column-tabbed-display = [ ];
          "Mod+BracketLeft".action.consume-or-expel-window-left = [ ];
          "Mod+BracketRight".action.consume-or-expel-window-right = [ ];
          "Mod+T".action.toggle-window-floating = [ ];
          "Mod+Shift+T".action.switch-focus-between-floating-and-tiling = [ ];
          "Mod+Tab".action.toggle-overview = [ ];

          # Focus (arrows + HJKL)
          "Mod+Left".action.focus-column-left = [ ];
          "Mod+Right".action.focus-column-right = [ ];
          "Mod+Up".action.focus-window-or-workspace-up = [ ];
          "Mod+Down".action.focus-window-or-workspace-down = [ ];
          "Mod+H".action.focus-column-left = [ ];
          "Mod+L".action.focus-column-right = [ ];
          "Mod+K".action.focus-window-or-workspace-up = [ ];
          "Mod+J".action.focus-window-or-workspace-down = [ ];

          # Move
          "Mod+Shift+Left".action.move-column-left-or-to-monitor-left = [ ];
          "Mod+Shift+Right".action.move-column-right-or-to-monitor-right = [ ];
          "Mod+Shift+Up".action.move-window-up-or-to-workspace-up = [ ];
          "Mod+Shift+Down".action.move-window-down-or-to-workspace-down = [ ];
          "Mod+Shift+H".action.move-column-left-or-to-monitor-left = [ ];
          "Mod+Shift+L".action.move-column-right-or-to-monitor-right = [ ];
          "Mod+Shift+K".action.move-window-up-or-to-workspace-up = [ ];
          "Mod+Shift+J".action.move-window-down-or-to-workspace-down = [ ];

          # Monitors
          "Mod+Ctrl+Left".action.focus-monitor-left = [ ];
          "Mod+Ctrl+Right".action.focus-monitor-right = [ ];
          # Send the focused window to the other screen in one press.
          "Mod+Alt+Left".action.move-column-to-monitor-left = [ ];
          "Mod+Alt+Right".action.move-column-to-monitor-right = [ ];
          "Mod+Ctrl+Shift+Left".action.move-workspace-to-monitor-left = [ ];
          "Mod+Ctrl+Shift+Right".action.move-workspace-to-monitor-right = [ ];

          # Workspaces
          "Mod+1".action.focus-workspace = 1;
          "Mod+2".action.focus-workspace = 2;
          "Mod+3".action.focus-workspace = 3;
          "Mod+4".action.focus-workspace = 4;
          "Mod+5".action.focus-workspace = 5;
          "Mod+6".action.focus-workspace = 6;
          "Mod+Shift+1".action.move-column-to-workspace = 1;
          "Mod+Shift+2".action.move-column-to-workspace = 2;
          "Mod+Shift+3".action.move-column-to-workspace = 3;
          "Mod+Shift+4".action.move-column-to-workspace = 4;
          "Mod+Shift+5".action.move-column-to-workspace = 5;
          "Mod+Shift+6".action.move-column-to-workspace = 6;
          "Mod+WheelScrollDown" = {
            cooldown-ms = 150;
            action.focus-workspace-down = [ ];
          };
          "Mod+WheelScrollUp" = {
            cooldown-ms = 150;
            action.focus-workspace-up = [ ];
          };

          # Screenshots
          "Print".action.screenshot = [ ];
          "Mod+Print".action.screenshot-window = [ ];
          "Mod+Shift+S".action.screenshot = [ ];

          # Media keys (go through Noctalia so the OSD shows)
          "XF86AudioRaiseVolume" = noctalia [ "volume-up" ] // {
            allow-when-locked = true;
          };
          "XF86AudioLowerVolume" = noctalia [ "volume-down" ] // {
            allow-when-locked = true;
          };
          "XF86AudioMute" = noctalia [ "volume-mute" ] // {
            allow-when-locked = true;
          };
          "XF86AudioMicMute" = noctalia [ "mic-mute" ] // {
            allow-when-locked = true;
          };
          "XF86AudioPlay".action.spawn = [
            "playerctl"
            "play-pause"
          ];
          "XF86AudioNext".action.spawn = [
            "playerctl"
            "next"
          ];
          "XF86AudioPrev".action.spawn = [
            "playerctl"
            "previous"
          ];

          "Mod+Ctrl+Shift+Q".action.quit = [ ];
        };
      };
    };
}
