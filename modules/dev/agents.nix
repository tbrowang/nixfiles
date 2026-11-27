# Global agent instructions, versioned in this repo and linked live (out of the
# store) so agents and you can edit them without a rebuild.
#
# Skills are not vendored: they come from `npx skills` (lock file in
# ~/.agents/.skill-lock.json) and some carry third-party licences. Copy them from
# the Mac once:
#   rsync -a ~/.agents/ desktop:.agents/
#   rsync -a ~/.codex/skills/ desktop:.codex/skills/   # Codex has its own set
# ~/.claude/skills points at ~/.agents/skills, like on the Mac.
{
  flake.modules.homeManager.agents =
    { config, ... }:
    let
      link = config.lib.file.mkOutOfStoreSymlink;
      home = config.home.homeDirectory;
      instructions = link "${home}/nixfiles/assets/agents/AGENTS.md";
    in
    {
      home.file = {
        ".claude/CLAUDE.md".source = instructions;
        ".codex/AGENTS.md".source = instructions;
        ".claude/skills".source = link "${home}/.agents/skills";
      };
    };
}
