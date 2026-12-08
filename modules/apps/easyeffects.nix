# EasyEffects: mic chain (RNNoise > 80 Hz high-pass > gate > compressor) and music
# ducking on the output, triggered by the "communication_sink" that tuyau.nix declares
# (Discord plays into it). Presets are native exports, copied verbatim from
# Vincent-HD/.nixfiles modules/easyeffects. Needs the "tuyau" feature for ducking.
# `easyeffects-ducking` backs the bar button in noctalia.nix.
{
  flake.modules.homeManager.easyeffects =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Preset exports omit the external sidechain device, so merge it into the
      # writable compressor database before each start.
      sidechainSettings = pkgs.writeShellApplication {
        name = "easyeffects-sidechain";
        runtimeInputs = [ pkgs.kdePackages.kconfig ];
        text = ''
          kwriteconfig6 \
            --file ${lib.escapeShellArg "${config.xdg.configHome}/easyeffects/db/compressorrc"} \
            --group soe --group 'Compressor#0' \
            --key sidechainInputDevice communication_sink
        '';
      };

      # Switch between the two output presets, as Vincent's bar button does. Noctalia's
      # custom_button has no polling command, so the script sets the glyph itself.
      ducking = pkgs.writeShellApplication {
        name = "easyeffects-ducking";
        # Noctalia only when its feature is on; the glyph step is skipped otherwise.
        runtimeInputs = [
          config.services.easyeffects.package
        ]
        ++ lib.optional (config.programs ? noctalia) config.programs.noctalia.package;
        text = ''
          on="Music Ducking"
          off="Without Music Ducking"
          current=$(easyeffects -a output)
          case "''${1:-toggle}" in
            toggle) if [ "$current" = "$on" ]; then easyeffects -l "$off"; else easyeffects -l "$on"; fi ;;
            off) easyeffects -l "$off" ;;
            sync) ;;
            *) echo "usage: easyeffects-ducking [toggle|off|sync]" >&2; exit 2 ;;
          esac
          sleep 0.5
          if [ "$(easyeffects -a output)" = "$on" ]; then glyph=music-down; else glyph=music; fi
          if command -v noctalia >/dev/null; then
            noctalia msg config-set widget.ducking.glyph "'$glyph'" >/dev/null
          fi
        '';
      };
    in
    {
      services.easyeffects = {
        enable = true;
        preset = {
          input = "Basic microphone chain";
          output = "Music Ducking";
        };
        extraPresets = {
          "Basic microphone chain" = lib.importJSON ../../assets/easyeffects/basic-microphone-chain.json;
          "Music Ducking" = lib.importJSON ../../assets/easyeffects/music-ducking.json;
          "Without Music Ducking" = lib.importJSON ../../assets/easyeffects/without-music-ducking.json;
        };
        # No device pinned: the mic chain follows the default input.
        settings.Window.autostartOnLogin = false;
      };

      home.packages = [ ducking ];

      # HM's ExecStartPre is a scalar, so append through a drop-in. Start after tuyau,
      # which creates the communication sink used as the sidechain. Once HM's
      # ExecStartPost has loaded the presets, match the bar glyph (fails harmlessly
      # if Noctalia isn't up yet).
      xdg.configFile."systemd/user/easyeffects.service.d/sidechain.conf".text = ''
        [Unit]
        After=tuyau.service
        Wants=tuyau.service

        [Service]
        ExecStartPre=${lib.getExe sidechainSettings}
        ExecStartPost=-${lib.getExe ducking} sync
      '';

      # Mask the app-created XDG autostart entry; the HM service owns startup.
      xdg.configFile."autostart/com.github.wwmm.easyeffects.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=EasyEffects
        Hidden=true
      '';
    };
}
