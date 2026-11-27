# Global instructions (all agents, every project)

Linked to ~/.claude/CLAUDE.md and ~/.codex/AGENTS.md from ~/nixfiles/assets/agents/AGENTS.md.
Edit it there; changes apply immediately.

## This machine

- NixOS, managed declaratively from `~/nixfiles` (see its AGENTS.md).
- Do not install software imperatively (`nix-env`, `nix profile install`, global
  `npm i -g` for system tools). For a one-off command use `, <cmd>` (comma) or
  `nix run nixpkgs#<pkg>`; for a project, add a `flake.nix`/`devenv`/`mise` file
  with direnv. For something permanent, propose a change to `~/nixfiles`.
- Never use `sudo`. To apply a system change, use `nixfiles-rebuild switch`; the
  user approves it in a password dialog.
- Prebuilt binaries (npm postinstall, mason, Playwright) run through nix-ld.
- Containers: Docker and Podman; GPU with `--device nvidia.com/gpu=all`.
- Version control: jj (colocated with git) and git; `gh` is authenticated.
- Secrets live in 1Password; read them with `op read`/`op run`, never write them to files.
