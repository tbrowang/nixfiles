{
  flake.modules.homeManager.pen-dev =
    { pkgs, lib, ... }:
    let
      pen = pkgs.appimageTools.wrapType2 (finalAttrs: {
        pname = "pen-dev";
        version = "2.0.0";

        src = pkgs.fetchurl {
          url = "https://github.com/highagency/pen-desktop-releases/releases/download/v${finalAttrs.version}/Pen-${finalAttrs.version}-linux-x86_64.AppImage";
          hash = "sha256-Ln9mUtIXfwg2XyBQWXrMEmR2+TuOSgHAuO1TbwRauhA=";
        };

        # AppRun probes user namespaces with unshare before starting Electron.
        extraPkgs = pkgs: [ pkgs.util-linux ];

        extraInstallCommands = ''
          install -Dm444 ${finalAttrs.contents}/pen.desktop -t "$out/share/applications"
          install -Dm444 ${finalAttrs.contents}/pen.png -t "$out/share/icons/hicolor/512x512/apps"
          substituteInPlace "$out/share/applications/pen.desktop" \
            --replace-fail 'Exec=AppRun --no-sandbox %U' 'Exec=pen-dev %U'
        '';

        meta = {
          description = "Desktop design editor for .pen files";
          homepage = "https://www.pen.dev/";
          license = lib.licenses.unfree;
          mainProgram = "pen-dev";
          platforms = [ "x86_64-linux" ];
        };
      });
    in
    {
      home.packages = [ pen ];
    };
}
