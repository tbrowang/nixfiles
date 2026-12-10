# OBS (NVENC), Spotify, Discord, video/image viewers.
{
  flake.modules.nixos.media =
    { pkgs, ... }:
    {
      programs.obs-studio = {
        enable = true;
        enableVirtualCamera = true;
        plugins = with pkgs.obs-studio-plugins; [
          wlrobs
          obs-pipewire-audio-capture
          obs-vkcapture
        ];
      };
      # Spotify Connect / local discovery
      networking.firewall.allowedTCPPorts = [ 57621 ];
      networking.firewall.allowedUDPPorts = [ 5353 ];
    };

  flake.modules.homeManager.media =
    { pkgs, ... }:
    {
      # Discord: Equibop (Vesktop fork with Equicord plugins), as in Vincent-HD/.nixfiles.
      # Wayland screen share works; hardware decode goes through VA-API (nvidia.nix).
      programs.equibop.enable = true;

      programs.mpv = {
        enable = true;
        config = {
          hwdec = "auto-safe"; # NVDEC on the GTX 1070
          vo = "gpu-next";
        };
      };

      home.packages = with pkgs; [
        spotify
        loupe # images
        nautilus # file manager
        file-roller
        gnome-calculator
        # Boosh'Industries Studio (twitch-bot): VOD fetch and range export.
        ffmpeg # also provides ffprobe
        yt-dlp
      ];
    };
}
