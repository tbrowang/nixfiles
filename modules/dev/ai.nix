# AI coding agents. Claude Code and Codex come from numtide/llm-agents.nix: it
# tracks upstream releases daily, while nixpkgs-unstable lags by days or weeks
# (Codex refuses its newest models below a `minimal_client_version`).
# `nix flake update llm-agents` pulls the newest releases.
{ inputs, ... }:
{
  flake.modules.homeManager.ai =
    { pkgs, ... }:
    let
      llm-agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      home.packages = [
        llm-agents.claude-code
        llm-agents.codex
        pkgs.opencode
      ];
    };
}
