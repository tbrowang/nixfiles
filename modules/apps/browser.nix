{ inputs, ... }:
{
  flake.modules.homeManager.browser =
    { pkgs, ... }:
    let
      # Chromium does not use VA-API on NVIDIA by default; these flags turn it on
      # through nvidia-vaapi-driver. Check chrome://gpu ("Video Decode: Hardware
      # accelerated") and chrome://media-internals while a video plays. If video
      # glitches, remove commandLineArgs. WaylandWindowDecorations is repeated
      # because Chromium keeps only the last --enable-features.
      helium = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
        commandLineArgs = builtins.concatStringsSep " " [
          "--enable-features=WaylandWindowDecorations,AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL,VaapiOnNvidiaGPUs,VaapiIgnoreDriverChecks"
          "--ignore-gpu-blocklist"
        ];
      };
      desktop = "helium.desktop";
    in
    {
      home.packages = [ helium ];

      home.sessionVariables.BROWSER = "helium";

      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "text/html" = desktop;
          "application/pdf" = desktop;
          "x-scheme-handler/http" = desktop;
          "x-scheme-handler/https" = desktop;
          "x-scheme-handler/about" = desktop;
          "x-scheme-handler/unknown" = desktop;
        };
      };
    };
}
