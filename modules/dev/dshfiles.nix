# DSH (DeepSeek Harness) from a dshfiles source checkout, like on the Mac:
#   ~/dev/dshfiles  ← github.com/astahmer/dshfiles (jj/git checkout you work in)
#   ~/.local/bin/dsh ← shim written by `node scripts/install-launcher.mjs --apply`
#   ~/.dsh           ← DSH home (profiles, sessions, accounts) — copy it from the Mac if you want history
#
# DSH needs the *official* Node build pinned in .node-version (Nix's Node breaks its
# native loader), so Node comes from fnm and runs through nix-ld.
#
# First time: run `dshfiles-setup`, then `systemctl --user start dsh`.
# Web GUI: http://127.0.0.1:3080
{ config, ... }:
let
  username = config.nixfiles.username;
in
{
  flake.modules.nixos.dshfiles =
    { pkgs, ... }:
    {
      # Libraries for prebuilt binaries: official Node + native addons, and the
      # Playwright Chromium that `pnpm install:all` downloads for browser checks.
      programs.nix-ld = {
        enable = true;
        libraries = with pkgs; [
          stdenv.cc.cc.lib
          zlib
          openssl
          glib
          nss
          nspr
          atk
          at-spi2-atk
          at-spi2-core
          cups
          dbus
          expat
          libdrm
          libgbm
          libxkbcommon
          mesa
          pango
          cairo
          alsa-lib
          gtk3
          libx11
          libxcomposite
          libxdamage
          libxext
          libxfixes
          libxrandr
          libxcb
          libxshmfence
          systemd
        ];
      };
    };

  flake.modules.homeManager.dshfiles =
    { pkgs, config, ... }:
    let
      home = config.home.homeDirectory;
      checkout = "${home}/dev/dshfiles";

      setup = pkgs.writeShellApplication {
        name = "dshfiles-setup";
        runtimeInputs = with pkgs; [
          git
          jujutsu
          fnm
          coreutils
        ];
        text = ''
          checkout="${checkout}"
          if [ ! -d "$checkout" ]; then
            mkdir -p "$(dirname "$checkout")"
            git clone https://github.com/astahmer/dshfiles.git "$checkout"
            (cd "$checkout" && jj git init --colocate >/dev/null 2>&1 || true)
          fi
          cd "$checkout"

          version="$(tr -d '[:space:]' < .node-version)"
          eval "$(fnm env --shell bash)"
          fnm install "$version"
          fnm exec --using="$version" corepack enable
          fnm exec --using="$version" pnpm install:all
          fnm exec --using="$version" node scripts/install-launcher.mjs --apply

          echo
          echo "dsh is installed at ~/.local/bin/dsh."
          echo "Start it now:  systemctl --user start dsh   (it also starts at every login)"
          echo "Logs:          journalctl --user -u dsh -f"
          echo "Web GUI:       http://127.0.0.1:3080"
        '';
      };

      # DSH as an app: its own Helium window (no tabs or address bar), in the
      # launcher as "DSH". The Web GUI URL carries a session token that DSH
      # writes to ~/.dsh/runtime/web-url, so read it at launch.
      app = pkgs.writeShellApplication {
        name = "dsh-app";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.systemd
          pkgs.libnotify
        ];
        text = ''
          url_file="${home}/.dsh/runtime/web-url"
          if ! systemctl --user is-active --quiet dsh; then
            systemctl --user start dsh || true
          fi
          for _ in $(seq 60); do
            [ -s "$url_file" ] && break
            sleep 0.5
          done
          if [ ! -s "$url_file" ]; then
            notify-send "DSH" "DSH isn't running. Run dshfiles-setup, or check: journalctl --user -u dsh"
            exit 1
          fi
          exec helium --app="$(cat "$url_file")" "$@"
        '';
      };
    in
    {
      home.packages = [
        setup
        app
        pkgs.fnm
      ];

      xdg.desktopEntries.dsh = {
        name = "DSH";
        genericName = "DeepSeek Harness";
        comment = "DSH Web GUI in its own window";
        exec = "dsh-app";
        icon = "utilities-terminal";
        categories = [ "Development" ];
        # Wayland app ID Helium gives an --app window on localhost.
        settings.StartupWMClass = "chrome-localhost__-Default";
      };

      home.sessionPath = [ "${home}/.local/bin" ];

      programs.zsh.initContent = ''
        eval "$(${pkgs.fnm}/bin/fnm env --use-on-cd --version-file-strategy=recursive --shell zsh)"
      '';

      # Supervised DSH web host. Waits until dshfiles-setup has written the shim.
      systemd.user.services.dsh = {
        Unit = {
          Description = "DSH web host (dshfiles)";
          After = [ "network-online.target" ];
          ConditionPathExists = "${home}/.local/bin/dsh";
        };
        Service = {
          ExecStart = "${home}/.local/bin/dsh";
          WorkingDirectory = checkout;
          Environment = [
            "PATH=${home}/.local/bin:/etc/profiles/per-user/${username}/bin:/run/current-system/sw/bin:/run/wrappers/bin"
          ];
          # Optional, outside the Nix store: OP_SERVICE_ACCOUNT_TOKEN=… lets the
          # secret CLI read 1Password without a desktop-app prompt per call.
          EnvironmentFile = "-${home}/.config/dsh/secrets.env";
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "default.target" ];
      };
    };
}
