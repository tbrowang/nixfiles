# Stream the PC desktop to the Mac / iPhone with Moonlight (H.265/AV1 on NVENC).
# Setup: open https://localhost:47990 on the PC, create the admin login, then in
# Moonlight add the PC by its Tailscale name (`desktop`) and enter the PIN shown
# in Moonlight on that same page. Reachable only over Tailscale (tailscale0 is a
# trusted interface in remote-access.nix), never from the LAN or internet.
# CUDA build and high GPU priority from Vincent-HD/.nixfiles modules/sunshine.nix.
{
  flake.modules.nixos.sunshine =
    { lib, pkgs, ... }:
    {
      services.sunshine = {
        enable = true;
        autoStart = true; # user service, starts with the graphical session
        capSysAdmin = true; # needed for KMS screen capture on Wayland
        openFirewall = false;
        # CUDA: captured frames stay on the GPU on their way to NVENC (lower latency).
        package = pkgs.sunshine.override { cudaSupport = true; };
      };

      # CAP_SYS_NICE too, so the capture context runs at high GPU priority.
      security.wrappers.sunshine.capabilities = lib.mkForce "cap_sys_admin,cap_sys_nice+p";

      # Prebuilt CUDA packages (the CUDA Sunshine build is not on cache.nixos.org).
      nix.settings = {
        extra-substituters = [ "https://cache.nixos-cuda.org" ];
        extra-trusted-public-keys = [
          "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
        ];
      };
    };
}
