# OBS (NVENC), Spotify, video/image viewers. Discord is in discord-phoenix.nix.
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
