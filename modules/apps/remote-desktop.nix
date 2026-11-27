# Show the Mac's screen on the PC (the opposite of sunshine.nix). Reach the Mac
# by its Tailscale name.
#   pippin    → macOS built-in Screen Sharing in High-Performance mode
#               (HEVC 4:4:4, audio, clipboard, NVDEC decode). Nothing to install on
#               the Mac: System Settings → General → Sharing → Screen Sharing.
#               `pippin <mac> -u <mac-user>`, or launch it from the app menu.
#   Moonlight → Sunshine on the Mac
#   Parsec    → Parsec on the Mac
{ inputs, ... }:
{
  flake.modules.homeManager.remote-desktop =
    { pkgs, ... }:
    let
      upstream = inputs.pippin.packages.${pkgs.stdenv.hostPlatform.system}.default;
      # Upstream leaves out libfdk-aac (unfree) so pippin runs silent; add it for
      # audio, plus the NVIDIA driver libs for CUDA decoding.
      pippin = pkgs.symlinkJoin {
        name = "pippin-with-audio";
        paths = [ upstream ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          rm $out/bin/pippin
          makeWrapper ${upstream}/bin/pippin $out/bin/pippin \
            --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [ pkgs.fdk_aac ]}:/run/opengl-driver/lib
        '';
        meta.mainProgram = "pippin";
      };
    in
    {
      home.packages = [
        pippin
        pkgs.moonlight-qt
        pkgs.parsec-bin
      ];
    };
}
