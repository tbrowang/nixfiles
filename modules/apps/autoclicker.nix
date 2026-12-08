{ config, ... }:
{
  # ydotool writes to /dev/uinput, so it works on Wayland (niri) and in games,
  # unlike xdotool.
  flake.modules.nixos.autoclicker = {
    programs.ydotool.enable = true;
    users.users.${config.nixfiles.username}.extraGroups = [ "ydotool" ];
  };

  flake.modules.homeManager.autoclicker =
    { pkgs, ... }:
    {
      # `autoclicker [ms]` toggles: first call starts clicking left button every
      # [ms] (default 50), second call stops. Bind it to a key in niri if wanted.
      home.packages = [
        # GUI: same ydotool backend, GTK4 window with interval and button choice.
        (pkgs.stdenv.mkDerivation {
          name = "autoclicker-gui";
          dontUnpack = true;
          nativeBuildInputs = [
            pkgs.wrapGAppsHook4
            pkgs.gobject-introspection
          ];
          buildInputs = [ pkgs.gtk4 ];
          installPhase = ''
            install -Dm755 ${../../assets/autoclicker-gui.py} $out/bin/autoclicker-gui
            sed -i '1i #!${
              pkgs.python3.withPackages (ps: [ ps.pygobject3 ])
            }/bin/python3' $out/bin/autoclicker-gui
          '';
          preFixup = ''
            gappsWrapperArgs+=(--prefix PATH : ${pkgs.ydotool}/bin)
          '';
        })
        (pkgs.writeShellApplication {
          name = "autoclicker";
          runtimeInputs = [
            pkgs.ydotool
            pkgs.coreutils
            pkgs.procps
          ];
          text = ''
            interval_ms=''${1:-50}
            pidfile=''${XDG_RUNTIME_DIR:-/tmp}/autoclicker.pid
            if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
              kill "$(cat "$pidfile")"
              rm -f "$pidfile"
              echo "autoclicker stopped"
              exit 0
            fi
            echo "autoclicker started (''${interval_ms}ms), run again to stop"
            (
              while true; do
                ydotool click 0xC0
                sleep "$(awk "BEGIN{print $interval_ms/1000}")"
              done
            ) &
            echo $! > "$pidfile"
          '';
        })
      ];

      xdg.desktopEntries.autoclicker = {
        name = "Autoclicker";
        comment = "Click the mouse automatically";
        exec = "autoclicker-gui";
        icon = "input-mouse";
        categories = [ "Utility" ];
        terminal = false;
      };
    };
}
