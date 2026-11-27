# AI coding agents. nixpkgs-unstable tracks them closely; if you need the
# release from today, install with `npm i -g` / `bun i -g` instead.
{
  flake.modules.homeManager.ai =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        claude-code
        codex
        opencode
      ];
    };
}
