# Reach the PC from the Mac: `ssh tbrowang@desktop` over Tailscale.
{
  flake.modules.nixos.remote-access = {
    services.tailscale = {
      enable = true;
      useRoutingFeatures = "client";
    };

    services.openssh = {
      enable = true;
      openFirewall = false; # only reachable over the tailnet (below)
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
