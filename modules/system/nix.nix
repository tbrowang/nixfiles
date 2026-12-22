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
        max-jobs = "auto";
        # Prebuilt binaries for flake inputs (niri's cache is added by niri-flake).
        # Keys from neolectron/nixfiles and Christopher2K/nix-config.
        extra-substituters = [
          "https://nix-community.cachix.org"
          "https://noctalia.cachix.org"
          "https://devenv.cachix.org"
          "https://cache.numtide.com" # llm-agents.nix
        ];
        extra-trusted-public-keys = [
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
          "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
          "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        ];
      };

      # Dedupe the whole store weekly, including paths from before auto-optimise.
      nix.optimise.automatic = true;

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
