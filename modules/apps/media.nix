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
      programs.mpv.enable = true;

      home.packages = with pkgs; [
        spotify
        vesktop # Discord with working Wayland screen share
        loupe # images
        nautilus # file manager
        file-roller
        gnome-calculator
      ];
    };
}
