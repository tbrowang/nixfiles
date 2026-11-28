# Reach the PC from the Mac: `ssh tbrowang@desktop` over Tailscale.
{
  flake.modules.nixos.remote-access = {
    services.tailscale = {
      enable = true;
      useRoutingFeatures = "client";
    };

    services.openssh = {
      enable = true;
      # Also on the home network, so the PC is reachable before Tailscale is
      # logged in. Key-only login (below), so this is safe on the LAN.
      openFirewall = true;
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };

    networking.firewall = {
      trustedInterfaces = [ "tailscale0" ];
      allowedUDPPorts = [ 41641 ]; # tailscale direct connections
    };
  };
}
