# `nixfiles-rebuild`: apply this repo without sudo, approved by a desktop
# password dialog (Noctalia's polkit agent). Lets agents (DSH, Claude Code,
# Codex) rebuild the system while you stay in control of every apply.
#
#   nixfiles-rebuild build         # as you, no prompt
#   nixfiles-rebuild dry-activate  # prompt, shows what would change
#   nixfiles-rebuild switch        # prompt, applies now
#   nixfiles-rebuild boot          # prompt, applies on next boot
#
# Only those actions, only this repo, only from your user. Adapted from
# neolectron/nixfiles hosts/frostbit/rebuild-authorization.nix.
{ config, ... }:
let
  username = config.nixfiles.username;
in
{
  flake.modules.nixos.rebuild-authorization =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      repository = "/home/${username}/nixfiles";
      flake = "path:${repository}#${config.networking.hostName}";

      rootHelper = pkgs.writeShellApplication {
        name = "nixfiles-rebuild-root";
        runtimeInputs = [ pkgs.coreutils ];
        text = ''
          expected_uid="$(id -u ${lib.escapeShellArg username})"
          if [[ "''${PKEXEC_UID:-}" != "$expected_uid" ]]; then
            echo "Only ${username} may run this, through pkexec." >&2
            exit 1
          fi
          case "''${1:-}" in
            dry-activate | switch | boot) ;;
            *)
              echo "Usage: nixfiles-rebuild-root <dry-activate|switch|boot>" >&2
              exit 2
              ;;
          esac
          export PATH="$PATH:/run/current-system/sw/bin"
          exec /run/current-system/sw/bin/nixos-rebuild "$1" --flake ${lib.escapeShellArg flake}
        '';
      };

      policy = pkgs.writeTextDir "share/polkit-1/actions/org.nixfiles.rebuild.policy" ''
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE policyconfig PUBLIC
          "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
          "https://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
        <policyconfig>
          <vendor>nixfiles</vendor>
          <action id="org.nixfiles.rebuild">
            <description>Apply the NixOS configuration from ~/nixfiles</description>
            <message>Authentication is required to apply the nixfiles configuration</message>
            <defaults>
              <allow_any>no</allow_any>
              <allow_inactive>no</allow_inactive>
              <!-- Ask every time: an agent never gets a cached approval. -->
              <allow_active>auth_admin</allow_active>
            </defaults>
            <annotate key="org.freedesktop.policykit.exec.path">${lib.getExe rootHelper}</annotate>
          </action>
        </policyconfig>
      '';

      userCommand = pkgs.writeShellApplication {
        name = "nixfiles-rebuild";
        runtimeInputs = [ pkgs.nix-output-monitor ];
        text = ''
          action="''${1:-}"
          case "$action" in
            build)
              cd ${lib.escapeShellArg repository}
              exec nom build ".#nixosConfigurations.${config.networking.hostName}.config.system.build.toplevel" --no-link
              ;;
            dry-activate | switch | boot)
              exec /run/wrappers/bin/pkexec ${lib.getExe rootHelper} "$action"
              ;;
            *)
              echo "Usage: nixfiles-rebuild <build|dry-activate|switch|boot>" >&2
              exit 2
              ;;
          esac
        '';
      };
    in
    {
      environment.systemPackages = [
        rootHelper
        policy
        userCommand
      ];
      security.polkit = {
        enable = true;
        # nixpkgs made the setuid wrapper opt-in; nixfiles-rebuild calls it.
        enablePkexecWrapper = true;
      };
    };
}
