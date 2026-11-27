{ inputs, config, ... }:
let
  username = config.nixfiles.username;
in
{
  flake.modules.nixos.nix =
    { pkgs, ... }:
    {
      nixpkgs.config.allowUnfree = true;

      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [
          "root"
          username
        ];
        auto-optimise-store = true;
        substituters = [ "https://nix-community.cachix.org" ];
        trusted-public-keys = [
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        ];
      };

      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };

      # Run unpatched binaries (VS Code server, npm prebuilt binaries, etc.).
      programs.nix-ld.enable = true;

      # `nh os switch` — nicer rebuilds with a diff of what changed.
      programs.nh = {
        enable = true;
        flake = "/home/${username}/nixfiles";
      };

      environment.systemPackages = with pkgs; [
        nix-output-monitor
        nvd
      ];
    };

  flake.modules.homeManager.nix = {
    imports = [ inputs.nix-index-database.homeModules.nix-index ];
    programs.nix-index-database.comma.enable = true;
  };
}
