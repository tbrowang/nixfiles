{ inputs, ... }:
{
  # Browser policy, read by Chromium-based browsers from /etc/chromium/policies.
  # Helium contains this path, but I have not confirmed it reads it: check
  # chrome://policy after a switch and restart.
  flake.modules.nixos.browser = {
    environment.etc."chromium/policies/managed/extensions.json".text = builtins.toJSON {
      # "extension id;update url" (Chrome Web Store). 7TV settings cannot be set
      # from policy: import assets/helium/7tv-settings.json in 7TV's settings.
      ExtensionInstallForcelist = [
        "lppmekppnliemjclknbagdhoocikieoi;https://clients2.google.com/service/update2/crx" # 7TV
      ];

      # Helium's built-in uBlock Origin reads this as managed storage.
      "3rdparty".extensions.blockjmkbacgjkknlgpkjjiijinjdanf = {
        # Replaces "My filters". Needed to enable the scriptlet below.
        toOverwrite.filters = [ "twitch.tv##+js(twitch-videoad)" ];
        # Permalink (no auto-update) to vaft from pixeltris/TwitchAdSolutions.
        # The repo is archived, so the script gets no fixes when Twitch changes.
        # If ads come back, try the TTV LOL PRO extension instead.
        advancedSettings = [
          [
            "userResourcesLocation"
            "https://raw.githubusercontent.com/pixeltris/TwitchAdSolutions/f8f86706daf90daa534b26bce5b2f01238667d5f/vaft/vaft-ublock-origin.js"
          ]
        ];
      };
    };
  };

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
