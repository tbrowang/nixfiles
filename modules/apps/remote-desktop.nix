# Clients for showing the Mac's screen on the PC (the opposite of sunshine.nix).
# Reach the Mac by its Tailscale name.
#   Moonlight → Sunshine on the Mac (best quality / latency)
#   Remmina   → macOS Screen Sharing (VNC, built into macOS, nothing to install there)
#   Parsec    → Parsec on the Mac
{
  flake.modules.homeManager.remote-desktop =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        moonlight-qt
        remmina
        parsec-bin
      ];
    };
}
