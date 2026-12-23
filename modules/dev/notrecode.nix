# NOTREcode (the harness replacing DSH) from a dedicated jj workspace that only
# follows main@origin, so the global command never runs a half-edited checkout:
#   ~/NOTREcode           ← the checkout you work in (jj, colocated)
#   ~/dev/notrecode-live  ← workspace of it that `notre-update` creates and moves
#   ~/.notrecode          ← NOTREcode home (config, accounts, threads, memory)
#
# `notre` runs the bundle `notre-update` builds while its stamp names the
# workspace's commit, else the sources (same idea as astahmer/nixfiles devClis,
# written here from its docs). NOTRE_UPDATE_COMMAND tells `notre upgrade` how
# this install updates. Node is the official build pinned in .node-version (fnm,
# through nix-ld, set up by the dshfiles module).
#
# First time: `notre-update`, then `systemctl --user start notrecode-serve`.
# Web UI: the "NOTREcode" app, or http://127.0.0.1:7340 (`notre web login`).
_: {
  flake.modules.homeManager.notrecode =
    { pkgs, config, ... }:
    let
      home = config.home.homeDirectory;
      repo = "${home}/NOTREcode";
      live = "${home}/dev/notrecode-live";
      port = "7340";
      relayPort = "8787";
      relayHttpsPort = "8446";
      pairPagePort = "8788";
      pairPageHttpsPort = "8447";

      # The standalone relay from the live checkout, on the Node it pins.
      relay = pkgs.writeShellScriptBin "notrecode-relay" ''
        set -u
        version="$(tr -d '[:space:]v' < "${live}/.node-version")"
        exec "${home}/.local/share/fnm/node-versions/v$version/installation/bin/node" "${live}/plugins/relay/src/node.ts"
      '';

      # Not writeShellApplication: it must exec the checkout's Node with the
      # caller's PATH untouched, so children see the same tools as the shell.
      notre = pkgs.writeShellScriptBin "notre" ''
        set -u
        checkout="''${NOTRE_CHECKOUT:-${live}}"
        if [ ! -f "$checkout/apps/cli/src/main.ts" ] || [ ! -d "$checkout/node_modules" ]; then
          echo "notre: no installed checkout at $checkout; run notre-update" >&2
          exit 1
        fi
        version="$(tr -d '[:space:]v' < "$checkout/.node-version")"
        node="${home}/.local/share/fnm/node-versions/v$version/installation/bin/node"
        if [ ! -x "$node" ]; then
          echo "notre: Node $version is missing; run: fnm install $version" >&2
          exit 1
        fi
        export NOTRE_UPDATE_COMMAND=notre-update
        entry="$checkout/apps/cli/src/main.ts"
        # The bundle only for the tracked workspace (an override is one you edit),
        # and only while it was built from the commit the workspace sits on.
        if [ -z "''${NOTRE_CHECKOUT:-}" ] && [ -z "''${NOTRE_SOURCE:-}" ] && [ -f "$checkout/apps/cli/dist/notre.mjs" ]; then
          stamp="$(head -n1 "$checkout/apps/cli/dist/.source-commit" 2>/dev/null || true)"
          headCommit="$(${pkgs.git}/bin/git -C "$checkout" rev-parse HEAD 2>/dev/null || true)"
          if [ -n "$stamp" ] && [ "$stamp" = "$headCommit" ]; then
            entry="$checkout/apps/cli/dist/notre.mjs"
          fi
        fi
        exec "$node" "$entry" "$@"
      '';

      update = pkgs.writeShellApplication {
        name = "notre-update";
        runtimeInputs = with pkgs; [
          jujutsu
          git
          fnm
          coreutils
        ];
        text = ''
          repo="${repo}"
          live="${live}"
          if [ ! -d "$live" ]; then
            mkdir -p "$(dirname "$live")"
            jj -R "$repo" git fetch
            jj -R "$repo" workspace add --name notrecode-live -r main@origin "$live"
          fi
          cd "$live"
          jj git fetch
          if [ -n "$(jj diff --summary -r @)" ]; then
            echo "notre-update: $live has local edits; it only follows main@origin. Move them out first." >&2
            exit 1
          fi
          if [ "$(jj log --no-graph -r @- -T commit_id)" != "$(jj log --no-graph -r main@origin -T commit_id)" ]; then
            jj new main@origin
          fi
          version="$(tr -d '[:space:]v' < .node-version)"
          eval "$(fnm env --shell bash)"
          fnm install "$version"
          fnm exec --using="$version" corepack pnpm install --frozen-lockfile
          rm -f apps/cli/dist/.source-commit
          fnm exec --using="$version" node apps/cli/build.ts --no-binaries
          fnm exec --using="$version" node apps/web/src/build.ts
          echo "notre is at $(jj log --no-graph -r @- -T 'commit_id.short()')."
          if systemctl --user is-active --quiet notrecode-serve; then
            echo "Restart the server to use it: systemctl --user restart notrecode-serve"
          fi
        '';
      };

      # NOTREcode as an app in its own Helium window. A login link is one-use,
      # so each launch mints one; the browser session it opens lasts for days.
      app = pkgs.writeShellApplication {
        name = "notrecode-app";
        runtimeInputs = [
          notre
          pkgs.coreutils
          pkgs.curl
          pkgs.jq
          pkgs.systemd
          pkgs.libnotify
        ];
        text = ''
          systemctl --user is-active --quiet notrecode-serve || systemctl --user start notrecode-serve || true
          for _ in $(seq 60); do
            curl -fsS -o /dev/null "http://127.0.0.1:${port}/health" && break
            sleep 0.5
          done
          if ! link="$(notre --json web login | jq -er .link)"; then
            notify-send "NOTREcode" "The server isn't answering. Check: journalctl --user -u notrecode-serve"
            exit 1
          fi
          exec helium --app="$link" "$@"
        '';
      };
    in
    {
      home.packages = [
        notre
        update
        app
      ];

      xdg.desktopEntries.notrecode = {
        name = "NOTREcode";
        genericName = "Coding agent harness";
        comment = "NOTREcode web UI in its own window";
        exec = "notrecode-app";
        icon = "utilities-terminal";
        categories = [ "Development" ];
        settings.StartupWMClass = "chrome-127.0.0.1__-Default";
      };

      # The unit `notre serve install` would write (apps/cli/src/commands/serve-install.ts),
      # declared here instead. Same name, so `notre doctor` and takeovers recognize it.
      systemd.user.services.notrecode-serve = {
        Unit = {
          Description = "NOTREcode server (notre serve on 127.0.0.1:${port})";
          After = [ "network-online.target" ];
          ConditionPathExists = "${live}/node_modules";
        };
        Service = {
          Type = "simple";
          # The project folder, not home: the file tools and project instructions
          # load only when the server starts inside a project, and without them
          # every thread with no JJ workspace fails on `workspace.root`.
          WorkingDirectory = repo;
          ExecStart = "${notre}/bin/notre serve --host 127.0.0.1 --port ${port}";
          Environment = [
            "NO_COLOR=1"
            "NOTRECODE_HOME=${home}/.notrecode"
            "NOTRECODE_SERVE_UNIT=notrecode-serve.service"
            "PATH=${home}/.local/bin:/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin:/run/wrappers/bin"
          ];
          # Optional, outside the store: OP_SERVICE_ACCOUNT_TOKEN=… for 1Password.
          EnvironmentFile = "-${home}/.config/notrecode/secrets.env";
          Restart = "on-failure";
          RestartSec = 5;
          # A takeover hands the main pid over with systemd-notify; a restart
          # must not kill the process supervisor living in this cgroup.
          NotifyAccess = "all";
          KillMode = "process";
        };
        Install.WantedBy = [ "default.target" ];
      };

      # The end-to-end encrypted relay phones pair through (`notre pair`). It only
      # forwards ciphertext. Reached over the tailnet, set up once by hand:
      #   tailscale serve --bg --https=${relayHttpsPort} http://127.0.0.1:${relayPort}
      #   notre config set relay.url wss://<machine>.<tailnet>.ts.net:${relayHttpsPort}
      #   relay.appUrl: see notrecode-pair-page below.
      systemd.user.services.notrecode-relay = {
        Unit = {
          Description = "NOTREcode relay (127.0.0.1:${relayPort})";
          After = [ "network-online.target" ];
          ConditionPathExists = "${live}/node_modules";
        };
        Service = {
          Type = "simple";
          WorkingDirectory = live;
          ExecStart = "${relay}/bin/notrecode-relay";
          Environment = [
            "NO_COLOR=1"
            "NOTRECODE_RELAY_HOST=127.0.0.1"
            "NOTRECODE_RELAY_PORT=${relayPort}"
          ];
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "default.target" ];
      };

      # The page a pairing link opens (relay.appUrl): the static web build, no
      # sign-in in front of it, since it reaches the installation through the
      # relay. `notre serve` itself asks a new browser to request access first.
      #   tailscale serve --bg --https=${pairPageHttpsPort} http://127.0.0.1:${pairPagePort}
      #   notre config set relay.appUrl https://<machine>.<tailnet>.ts.net:${pairPageHttpsPort}/
      systemd.user.services.notrecode-pair-page = {
        Unit = {
          Description = "NOTREcode pairing page (static web build on 127.0.0.1:${pairPagePort})";
          ConditionPathExists = "${live}/apps/web/dist";
        };
        Service = {
          Type = "simple";
          ExecStart = "${pkgs.python3}/bin/python3 -m http.server ${pairPagePort} --bind 127.0.0.1 --directory ${live}/apps/web/dist";
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "default.target" ];
      };
    };
}
