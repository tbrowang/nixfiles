# AI coding agents. nixpkgs-unstable tracks them closely; Codex comes from
# OpenAI's release package because its newest models need a newer client.
{
  flake.modules.homeManager.ai =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.claude-code
        (pkgs.callPackage ./_codex/package.nix { })
        pkgs.opencode
      ];
    };
}
