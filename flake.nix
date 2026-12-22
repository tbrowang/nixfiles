{
  description = "tbrowang's NixOS workstation";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Framework: every .nix file under modules/ and hosts/ is a flake-parts
    # module (the "dendritic" pattern). Files or folders starting with `_`
    # are skipped by import-tree.
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative niri settings (programs.niri.settings) for NixOS + Home Manager.
    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Bar, launcher, notifications, control center, lock screen.
    noctalia = {
      url = "github:noctalia-dev/noctalia/v5.5.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # One colour scheme + fonts applied to every app.
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Helium browser (ungoogled-chromium based, no ads/telemetry).
    helium = {
      url = "github:amaanq/helium-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Mac → PC: client for macOS High-Performance Screen Sharing (as in Christopher2K/nix-config).
    pippin = {
      url = "github:jonesy827/pippin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # `nix-locate` / `,` (comma) to run anything without installing it.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative PipeWire patchbay (graph editor + CLI), as in Vincent-HD/.nixfiles.
    tuyau = {
      url = "github:Vincent-HD/tuyau";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Claude Code + Codex, updated daily (nixpkgs lags days to weeks).
    # No `follows`: its README says to keep its own pinned nixpkgs so
    # cache.numtide.com hits (see modules/system/nix.nix).
    llm-agents.url = "github:numtide/llm-agents.nix";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.flake-parts.flakeModules.modules
        inputs.home-manager.flakeModules.home-manager
        (inputs.import-tree ./modules)
        (inputs.import-tree ./hosts)
      ];
    };
}
