# Global agent instructions, versioned in this repo and linked live (out of the
# store) so agents and you can edit them without a rebuild.
#
# Skills are not vendored: they come from `npx skills` (lock file in
# ~/.agents/.skill-lock.json) and some carry third-party licences. Copy them from
# the Mac once:
#   rsync -a ~/.agents/ desktop:.agents/
#   rsync -a ~/.codex/skills/ desktop:.codex/skills/   # Codex has its own set
# ~/.claude/skills points at ~/.agents/skills, like on the Mac.
{ inputs, ... }:
let
  astOutlineFor = pkgs: pkgs.callPackage ./_ast-outline/package.nix { };
in
{
  # `nix build .#ast-outline` builds it as the user, without a rebuild.
  flake.packages.x86_64-linux.ast-outline = astOutlineFor inputs.nixpkgs.legacyPackages.x86_64-linux;

  flake.modules.homeManager.agents =
    { config, pkgs, ... }:
    let
      link = config.lib.file.mkOutOfStoreSymlink;
      home = config.home.homeDirectory;
      instructions = link "${home}/nixfiles/assets/agents/AGENTS.md";
    in
    {
      # The instructions tell agents to explore code with it.
      home.packages = [ (astOutlineFor pkgs) ];

      home.file = {
        ".claude/CLAUDE.md".source = instructions;
        ".codex/AGENTS.md".source = instructions;
        ".dsh/AGENTS.md".source = instructions;
        # NOTREcode reads global instructions from ~/.config/notrecode.
        ".config/notrecode/AGENTS.md".source = instructions;
        ".claude/skills".source = link "${home}/.agents/skills";
      };
    };
}
