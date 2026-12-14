# Toptal Tracker (TopTracker): time tracker. Not in nixpkgs, so this repackages
# the vendor's Ubuntu .deb, a Qt6 app that bundles most of its libraries.
let
  mkToptracker =
    pkgs:
    pkgs.stdenv.mkDerivation (finalAttrs: {
      pname = "toptracker";
      version = "1.7.8-7635";

      # tracker-api.toptal.com/desktop/latest/debian redirects here.
      src = pkgs.fetchurl {
        url = "https://d101nvfmxunqnl.cloudfront.net/desktop/builds/debian/toptracker_${finalAttrs.version}_amd64.deb";
        hash = "sha256-GTSpMiWaRltCdAT2oKhfBsOcDhJHXu9lgrDqtC1Pv9I=";
      };

      nativeBuildInputs = with pkgs; [
        dpkg
        autoPatchelfHook
        makeWrapper
      ];

      buildInputs = with pkgs; [
        stdenv.cc.cc.lib
        glib
        dbus
        gtk3
        libappindicator-gtk3
        libxkbcommon
        libevdev
        udev
        pipewire
        libGL
        libx11
        libxcb
        libxscrnsaver
        libxcb-image
        libxcb-keysyms
        libxcb-render-util
        libxcb-wm
        libxcb-cursor
        wayland
        curl
        # Replaces the bundled ffmpeg 4 (same sonames), whose Ubuntu codec
        # dependencies nixpkgs no longer ships. Only Qt's media plugin loads it.
        ffmpeg_4
      ];

      # Ubuntu 22 soname, only wanted by the TIFF image plugin.
      autoPatchelfIgnoreMissingDeps = [ "libtiff.so.5" ];

      installPhase = ''
        runHook preInstall
        mkdir -p $out/opt $out/bin
        cp -r opt/toptracker $out/opt/
        rm $out/opt/toptracker/lib/lib{avcodec,avformat,avutil,swresample,swscale}.so.*
        # The .deb ships these two Qt libraries without their soname links.
        for lib in libQt6WaylandEglClientHwIntegration libQt6WlShellIntegration; do
          ln -s $lib.so $out/opt/toptracker/lib/$lib.so.6
        done
        # The Wayland installer script uses sudo and /usr/local; the NixOS half
        # of this feature runs the daemon instead.
        rm $out/opt/toptracker/bin/install-input-counter.sh
        makeWrapper $out/opt/toptracker/bin/TopTracker $out/bin/toptracker
        ln -s $out/opt/toptracker/bin/input-counter $out/bin/input-counter
        install -Dm444 usr/share/applications/toptracker.desktop -t $out/share/applications
        substituteInPlace $out/share/applications/toptracker.desktop \
          --replace-fail 'Exec=/usr/bin/toptracker' 'Exec=toptracker' \
          --replace-fail 'Icon=/opt/toptracker/icon.png' "Icon=$out/opt/toptracker/icon.png"
        runHook postInstall
      '';

      meta = {
        description = "Toptal's free time tracker";
        homepage = "https://www.toptal.com/tracker";
        license = pkgs.lib.licenses.unfree;
        mainProgram = "toptracker";
        platforms = [ "x86_64-linux" ];
        sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
      };
    });
in
{
  # Under Wayland the app counts keyboard/mouse activity through a root daemon
  # that reads evdev and shares the counts in /dev/shm/tt_input_activity_monitor_shm.
  flake.modules.nixos.toptracker =
    { pkgs, ... }:
    {
      systemd.services.input-counter = {
        description = "TopTracker input activity counter";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = "${mkToptracker pkgs}/bin/input-counter --daemon";
          Restart = "always";
        };
      };
    };

  flake.modules.homeManager.toptracker =
    { pkgs, ... }:
    {
      home.packages = [ (mkToptracker pkgs) ];
    };
}
