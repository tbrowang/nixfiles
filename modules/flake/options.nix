# Flake-level options shared by every module (the "bridge" between scopes):
# NixOS and Home Manager modules close over these values lexically, so no
# specialArgs / osConfig plumbing is needed.
{ lib, ... }:
{
  options.nixfiles = {
    username = lib.mkOption {
      type = lib.types.str;
      description = "Primary user, set by the host.";
    };

    fullName = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Display name of the primary user.";
    };

    sshKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Public SSH keys allowed to log in as the primary user.";
    };
  };

  config = {
    # x86_64-linux for the PC, darwin so `nix fmt` / `nix flake check` work on the Mac.
    systems = [
      "x86_64-linux"
      "aarch64-darwin"
    ];

    perSystem =
      { pkgs, ... }:
      {
        formatter = pkgs.nixfmt-tree;
      };
  };
}
