# nixfiles

NixOS config for my desktop workstation (`desktop`): NVIDIA, niri + Noctalia, Stylix
theme, dev tooling, AI agents (Claude Code, Codex, DSH), Helium, media apps, Tailscale/SSH.

Layout follows the *dendritic* pattern (same as
[neolectron/nixfiles](https://github.com/neolectron/nixfiles) and
[Christopher2K/nix-config](https://github.com/Christopher2K/nix-config)): every `.nix`
file is a flake-parts module that defines one feature, with its NixOS half
(`flake.modules.nixos.<name>`) and Home Manager half (`flake.modules.homeManager.<name>`)
side by side. `import-tree` loads every file automatically; files starting with `_` are skipped.

```
flake.nix
hosts/desktop/default.nix                  feature list + user for this machine
hosts/desktop/_hardware-configuration.nix  generated on the PC (placeholder until then)
modules/flake/options.nix                  shared options (username, ssh keys), formatter
modules/system/   base, nix, locale, nvidia, sound, remote-access, rebuild-authorization, splash
modules/desktop/  niri, noctalia, vicinae, theme (stylix)
modules/apps/     browser, media, 1password, sunshine, remote-desktop
modules/dev/      shell, git, terminal, coding, neovim, ai, agents, dshfiles
assets/nvim/      Neovim config (linked live to ~/.config/nvim)
assets/agents/    global agent instructions (linked to ~/.claude/CLAUDE.md, ~/.codex/AGENTS.md)
.github/workflows check.yml: builds the system on every push; update.yml: weekly flake.lock PR
AGENTS.md         rules for agents editing this repo
```

Adding a feature: create `modules/<area>/<name>.nix` defining
`flake.modules.nixos.<name>` and/or `flake.modules.homeManager.<name>`, then add `"<name>"`
to `features` in `hosts/desktop/default.nix`.

## Install on the PC

1. Boot the [NixOS graphical ISO](https://nixos.org/download/) and install with the
   installer (UEFI, any user — it gets replaced). Reboot into the new system.
2. Clone this repo and plug in the real hardware config:
   ```sh
   nix-shell -p git
   git clone https://github.com/<you>/nixfiles ~/nixfiles
   cd ~/nixfiles
   nixos-generate-config --show-hardware-config > hosts/desktop/_hardware-configuration.nix
   git add -A
   ```
3. Check `hosts/desktop/default.nix`: `system.stateVersion` should match the
   version in `/etc/nixos/configuration.nix` from the installer.
   GTX 10xx or older card: set `hardware.nvidia.open = false` in `modules/system/nvidia.nix`.
4. Switch (first time, flakes are not enabled yet):
   ```sh
   sudo nixos-rebuild switch --flake .#desktop \
     --option experimental-features 'nix-command flakes'
   sudo passwd tbrowang   # if the installer user had another name
   reboot
   ```
5. After login:
   ```sh
   sudo tailscale up       # then `ssh tbrowang@desktop` from the Mac
   gh auth login
   ```
   Set your email in `modules/dev/git.nix`.
   1Password: sign in, then Settings → Developer → enable **Use the SSH agent** and
   **Integrate with 1Password CLI**. Install the 1Password extension in Helium.
   Sunshine: open https://localhost:47990, create the admin login, then in Moonlight
   (Mac / iPhone) add `desktop` and enter its PIN on that page.
6. DSH: `dshfiles-setup` (clones `astahmer/dshfiles` to `~/dev/dshfiles`, installs the
   pinned Node with fnm, runs `pnpm install:all` and writes `~/.local/bin/dsh`), then
   `systemctl --user start dsh` → http://127.0.0.1:3080. It starts at every login after that.
   To keep your accounts and history, copy `~/.dsh` from the Mac first
   (`rsync -a ~/.dsh/ tbrowang@desktop:.dsh/`).
7. Agent skills (not in the repo, see `modules/dev/agents.nix`), from the Mac:
   `rsync -a ~/.agents/ desktop:.agents/ && rsync -a ~/.codex/skills/ desktop:.codex/skills/`

## Everyday use

| Command | What it does |
|---|---|
| `rebuild` (`nh os switch`) | apply changes |
| `nixfiles-rebuild build\|dry-activate\|switch\|boot` | same, without sudo: a password dialog approves each apply (what agents use) |
| `update` (`nh os switch --update`) | update flake inputs + apply |
| `nix fmt` | format |
| `nix flake check` | evaluate everything |

Rollback: hold Space while the PC boots to show the boot menu and pick an older generation, or `sudo nixos-rebuild switch --rollback`.

## Keybinds (Mod = Super)

| Keys | Action |
|---|---|
| `Mod+Return` | Ghostty |
| `Mod+Space` | launcher (Vicinae) |
| `Mod+V` | clipboard history |
| `Mod+N` | control center |
| `Mod+Escape` | power menu |
| `Mod+Alt+L` | lock |
| `Mod+Q` | close window |
| `Mod+H/J/K/L` or arrows | focus |
| `Mod+Shift+H/J/K/L` | move |
| `Mod+1…6` / `Mod+Shift+1…6` | workspace / move to workspace |
| `Mod+R` | cycle column width (⅓, ½, ⅔, full) |
| `Mod+F` / `Mod+Shift+F` | maximize / fullscreen |
| `Mod+W` | tabbed column |
| `Mod+T` | float |
| `Mod+Tab` | overview |
| `Print`, `Mod+Shift+S` | screenshot |
| `Mod+Shift+/` | show all keybinds |

## Monitors

Run `niri msg outputs` and add an `outputs."<name>"` block in `modules/desktop/niri.nix`
(an example is in the comment there) for resolution, refresh rate and scale.

## Mac screen on the PC

Clients on the PC: pippin, Moonlight, Parsec (`modules/apps/remote-desktop.nix`).

- **pippin** (recommended, nothing to install on the Mac): on the Mac enable System
  Settings → General → Sharing → **Screen Sharing**, then on the PC
  `pippin <mac-tailscale-name> -u <mac-user>` (or open it from the launcher). It
  offers to save the password in the keyring. `--swap-ctrl-cmd` maps Ctrl to ⌘.
- **Moonlight**: install Sunshine on the Mac
  (`brew tap LizardByte/homebrew && brew install sunshine`), then add the Mac in Moonlight.
- **Parsec**: host from the Parsec app on the Mac, connect from Parsec on the PC.

## CI

Push to GitHub and the `Check` workflow builds the full system on Linux, which the
Mac can't do. `Update flake inputs` runs every Monday: it updates `flake.lock`,
builds, and opens a PR with the version diff only if the build passes. Enable
Settings → Actions → General → "Allow GitHub Actions to create and approve pull
requests" for it.
