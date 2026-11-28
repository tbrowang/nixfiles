# WireGuard client tooling. Tunnels are NetworkManager connections, imported at
# runtime (`nmcli connection import type wireguard file x.conf`), so keys stay
# out of the repo; keep the configs in 1Password.
{
  flake.modules.nixos.wireguard =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.wireguard-tools ];
      # Strict reverse-path filtering drops the tunnel's return traffic.
      networking.firewall.checkReversePath = "loose";
    };

  # Bar button (widget.vpn in noctalia.nix) that toggles the work tunnel.
  flake.modules.homeManager.wireguard =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      vpn = pkgs.writeShellApplication {
        name = "vpn-toggle";
        runtimeInputs = [
          pkgs.networkmanager
        ]
        ++ lib.optional (config.programs ? noctalia) config.programs.noctalia.package;
        text = ''
          name=tbrowang
          active() { nmcli -t -f NAME connection show --active | grep -qx "$name"; }
          case "''${1:-toggle}" in
            toggle) if active; then nmcli connection down "$name"; else nmcli connection up "$name"; fi ;;
            sync) ;;
            *) echo "usage: vpn-toggle [toggle|sync]" >&2; exit 2 ;;
          esac
          if active; then glyph=shield-lock; else glyph=shield-off; fi
          if command -v noctalia >/dev/null; then
            noctalia msg config-set widget.vpn.glyph "'$glyph'" >/dev/null
          fi
        '';
      };
    in
    {
      home.packages = [ vpn ];
    };
}
