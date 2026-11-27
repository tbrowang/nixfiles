# Stream the PC desktop to the Mac / iPhone with Moonlight (H.265/AV1 on NVENC).
# Setup: open https://localhost:47990 on the PC, create the admin login, then in
# Moonlight add the PC by its Tailscale name (`desktop`) and enter the PIN shown
# in Moonlight on that same page. Reachable only over Tailscale (tailscale0 is a
# trusted interface in remote-access.nix), never from the LAN or internet.
{
  flake.modules.nixos.sunshine = {
    services.sunshine = {
      enable = true;
      autoStart = true; # user service, starts with the graphical session
      capSysAdmin = true; # needed for KMS screen capture on Wayland
      openFirewall = false;
    };
  };
}
