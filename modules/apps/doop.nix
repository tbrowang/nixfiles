{ inputs, ... }:
let
  doopFor =
    pkgs:
    pkgs.stdenv.mkDerivation (finalAttrs: {
      pname = "doop";
      version = "0.15.1";

      src = pkgs.fetchurl {
        url = "https://github.com/doop-design/doop/releases/download/desktop-v${finalAttrs.version}/doop_${finalAttrs.version}_amd64.deb";
        hash = "sha256-hJ75aQYRAOxYtzFdSM5ZoPyz2EQDT8JZzlmYBG8sGKU=";
      };

      nativeBuildInputs = with pkgs; [
        autoPatchelfHook
        desktop-file-utils
        dpkg
        wrapGAppsHook3
      ];

      buildInputs = with pkgs; [
        cairo
        dbus
        gdk-pixbuf
        glib
        glib-networking # TLS for the hosted canvas
        gtk3
        libsoup_3
        stdenv.cc.cc.lib
        wayland
        webkitgtk_4_1
      ];

      dontUnpack = true;
      dontBuild = true;
      strictDeps = true;

      # Use the smaller Debian payload with Nix's GTK and WebKitGTK libraries.
      installPhase = ''
        runHook preInstall
        dpkg-deb -x "$src" .
        mkdir -p "$out"
        cp -r usr/bin usr/share "$out/"

        # The browser returns OAuth to doop://; GIO needs a URI-aware launcher.
        substituteInPlace "$out/share/applications/doop.desktop" \
          --replace-fail 'Exec=doop-desktop' "Exec=$out/bin/doop-desktop %u"
        desktop-file-validate "$out/share/applications/doop.desktop"
        runHook postInstall
      '';

      meta = {
        description = "Desktop client for the Doop collaborative design canvas";
        homepage = "https://doop.design/";
        license = pkgs.lib.licenses.agpl3Only;
        mainProgram = "doop-desktop";
        platforms = [ "x86_64-linux" ];
        sourceProvenance = with pkgs.lib.sourceTypes; [ binaryNativeCode ];
      };
    });
in
{
  flake.packages.x86_64-linux.doop = doopFor inputs.nixpkgs.legacyPackages.x86_64-linux;

  flake.modules.homeManager.doop =
    { pkgs, ... }:
    {
      home.packages = [ (doopFor pkgs) ];
      xdg.mimeApps = {
        enable = true;
        defaultApplications."x-scheme-handler/doop" = "doop.desktop";
        associations.added."x-scheme-handler/doop" = "doop.desktop";
      };
    };
}
