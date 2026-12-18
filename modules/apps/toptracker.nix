# Toptal Tracker (TopTracker): time tracker. Not in nixpkgs, so this repackages
# the vendor's Ubuntu .deb, a Qt6 app that bundles most of its libraries.
let
  mkToptracker =
    pkgs:
    pkgs.stdenv.mkDerivation (finalAttrs: {
      pname = "toptracker";
      version = "1.7.8-7635";

      # tracker-api.toptal.com/desktop/latest/debian redirects here.
      src = pkgs.fetchurl {
        url = "https://d101nvfmxunqnl.cloudfront.net/desktop/builds/debian/toptracker_${finalAttrs.version}_amd64.deb";
        hash = "sha256-GTSpMiWaRltCdAT2oKhfBsOcDhJHXu9lgrDqtC1Pv9I=";
      };

      nativeBuildInputs = with pkgs; [
        dpkg
        autoPatchelfHook
        makeWrapper
      ];

      buildInputs = with pkgs; [
        stdenv.cc.cc.lib
        glib
        dbus
        gtk3
        libappindicator-gtk3
        libxkbcommon
        libevdev
        udev
        pipewire
        libGL
        libx11
        libxcb
        libxscrnsaver
        libxcb-image
        libxcb-keysyms
        libxcb-render-util
        libxcb-wm
        libxcb-cursor
        wayland
        curl
        # Replaces the bundled ffmpeg 4 (same sonames), whose Ubuntu codec
        # dependencies nixpkgs no longer ships. Only Qt's media plugin loads it.
        ffmpeg_4
      ];

      # Ubuntu 22 soname, only wanted by the TIFF image plugin.
      autoPatchelfIgnoreMissingDeps = [ "libtiff.so.5" ];

      installPhase = ''
        runHook preInstall
        mkdir -p $out/opt $out/bin
        cp -r opt/toptracker $out/opt/
        rm $out/opt/toptracker/lib/lib{avcodec,avformat,avutil,swresample,swscale}.so.*
        # The .deb ships these two Qt libraries without their soname links.
        for lib in libQt6WaylandEglClientHwIntegration libQt6WlShellIntegration; do
          ln -s $lib.so $out/opt/toptracker/lib/$lib.so.6
        done
        # The Wayland installer script uses sudo and /usr/local; the NixOS half
        # of this feature runs the daemon instead.
        rm $out/opt/toptracker/bin/install-input-counter.sh
        makeWrapper $out/opt/toptracker/bin/TopTracker $out/bin/toptracker
        ln -s $out/opt/toptracker/bin/input-counter $out/bin/input-counter
        install -Dm444 usr/share/applications/toptracker.desktop -t $out/share/applications
        substituteInPlace $out/share/applications/toptracker.desktop \
          --replace-fail 'Exec=/usr/bin/toptracker' 'Exec=toptracker' \
          --replace-fail 'Icon=/opt/toptracker/icon.png' "Icon=$out/opt/toptracker/icon.png"
        runHook postInstall
      '';

      meta = {
        description = "Toptal's free time tracker";
        homepage = "https://www.toptal.com/tracker";
        license = pkgs.lib.licenses.unfree;
        mainProgram = "toptracker";
        platforms = [ "x86_64-linux" ];
        sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
      };
    });
in
{
  # Under Wayland the app counts keyboard/mouse activity through a root daemon
  # that reads evdev and shares the counts in /dev/shm/tt_input_activity_monitor_shm.
  flake.modules.nixos.toptracker =
    { pkgs, ... }:
    {
      systemd.services.input-counter = {
        description = "TopTracker input activity counter";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = "${mkToptracker pkgs}/bin/input-counter --daemon";
          Restart = "always";
        };
      };
    };

  # The tray icon only opens TopTracker's menu, which shows no time. This adds a
  # Noctalia bar widget: click starts/stops tracking, the label shows the
  # session and today's totals.
  flake.modules.homeManager.toptracker =
    {
      pkgs,
      lib,
      ...
    }:
    let
      toptracker = mkToptracker pkgs;

      # `status` prints "<off|stopped|idle|running> <session seconds> <today seconds>".
      # `toggle` clicks the project item in the tray menu, the same as doing it
      # by hand, or starts the app when it is not running.
      toptracker-bar = pkgs.writeShellApplication {
        name = "toptracker-bar";
        runtimeInputs = with pkgs; [
          coreutils
          gnugrep
          jq
          procps
          sqlite
          systemd
          util-linux
          toptracker
        ];
        text = ''
          data="$HOME/.local/share/TopTracker"

          tray_menu() {
            local item bus
            item=$(busctl --user --json=short get-property org.kde.StatusNotifierWatcher \
              /StatusNotifierWatcher org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems \
              | jq -r '.data[] | select(endswith("/top_tracker_app_indicator"))' | head -n1)
            [ -n "$item" ] || return 1
            bus=''${item%%/*}
            echo "$bus" "$(busctl --user --json=short get-property "$bus" "/''${item#*/}" \
              org.kde.StatusNotifierItem Menu | jq -r .data)"
          }

          status() {
            local now state=off session=0 start=0 last midnight email today
            now=$(date +%s)
            if pgrep -x TopTracker >/dev/null; then
              state=stopped
              # "Tracking <started|resumed|suspended|stopped> (project id: …)".
              # After the idle timeout TopTracker logs "suspended", not "stopped".
              last=$(grep -E '\] Tracking [a-z]+ \(project id' "$data/application.log" | tail -n1 || true)
              case $last in
                *"Tracking started"* | *"Tracking resumed"*)
                  state=running
                  start=$(date -d "''${last:1:19}" +%s)
                  session=$((now - start))
                  ;;
                *"Tracking suspended"*) state=idle ;;
              esac
            fi

            # The work log holds TopTracker's own total for the day per project,
            # manual entries included. It is updated at start/stop, so the running
            # session is added on top.
            midnight=$(date -d 'today 00:00' +%s)
            today=0
            if [ -f "$data/TopTracker.db" ]; then
              db="file:$data/TopTracker.db?mode=ro"
              email=$(sqlite3 "$db" 'select email from users order by logged desc limit 1' 2>/dev/null || true)
              if [ -n "$email" ]; then
                today=$(sqlite3 "$db" "select coalesce(sum(workedSeconds), 0)
                  from \"''${email}_work_log\" where lastWorked >= $midnight" 2>/dev/null || echo 0)
              fi
            fi
            echo "$state $session $((today + session))"
          }

          toggle() {
            local menu bus path id
            if ! menu=$(tray_menu); then
              setsid -f toptracker >/dev/null 2>&1
              return
            fi
            read -r bus path <<<"$menu"
            # Prefer the project being tracked (its icon is no longer "play").
            id=$(busctl --user --json=short call "$bus" "$path" com.canonical.dbusmenu GetLayout iias 0 -- -1 0 \
              | jq '[.data[1][2][] | .data | select(.[1]["icon-name"])]
                    | (map(select(.[1]["icon-name"].data != "gtk-media-play")) + .) | .[0][0]')
            [ "$id" != null ] || { echo "toptracker-bar: no project in the tray menu" >&2; exit 1; }
            busctl --user call "$bus" "$path" com.canonical.dbusmenu Event isvu "$id" clicked s "" 0
          }

          # Toptal's server closes an activity once it reaches 8 hours, and the
          # app then stops tracking. Stopping and starting again opens a new
          # activity before that happens.
          restart() {
            local _
            [ "$(status | cut -d' ' -f1)" = running ] || return 0
            toggle
            for _ in $(seq 20); do
              [ "$(status | cut -d' ' -f1)" = running ] || break
              sleep 0.5
            done
            toggle
          }

          case "''${1:-}" in
            status) status ;;
            toggle) toggle ;;
            restart) restart ;;
            *) echo "usage: toptracker-bar status|toggle|restart" >&2; exit 2 ;;
          esac
        '';
      };

      # Served to Noctalia as a read-only `path` plugin source.
      plugins = pkgs.linkFarm "noctalia-toptracker-plugin" {
        "toptracker/plugin.toml" = pkgs.writeText "plugin.toml" ''
          id         = "nixfiles/toptracker"
          name       = "TopTracker"
          version    = "1.0.0"
          plugin_api = 3
          author     = "nixfiles"

          [[widget]]
          id    = "timer"
          entry = "widget.luau"
        '';
        "toptracker/widget.luau" = pkgs.writeText "widget.luau" ''
          local bar = "${lib.getExe toptracker-bar}"
          local busy = false
          local previous = nil
          -- Restart a session at 7:55, before the server closes it at 8:00.
          local maxSession = 7 * 3600 + 55 * 60

          local function hm(seconds)
            local minutes = math.floor(seconds / 60)
            return string.format("%d:%02d", math.floor(minutes / 60), minutes % 60)
          end

          local function refresh()
            if busy then return end
            busy = true
            noctalia.runAsync(bar .. " status", function(result)
              busy = false
              local state, session, today = string.match(result.stdout or "", "(%a+) (%d+) (%d+)")
              if state == nil then
                barWidget.setGlyph("clock-exclamation")
                barWidget.setText("")
                barWidget.setTooltip("TopTracker: status failed")
                return
              end
              session, today = tonumber(session), tonumber(today)
              if state == "idle" and previous == "running" then
                noctalia.notifyError("TopTracker paused", "No input for the idle timeout. Time is not tracked until you start again.")
              end
              previous = state
              if state == "running" and session >= maxSession then
                busy = true
                noctalia.runAsync(bar .. " restart", function(r)
                  if r.exitCode ~= 0 then
                    noctalia.notifyError("TopTracker restart failed", r.stderr)
                  end
                  busy = false
                end)
              end
              if state == "running" then
                barWidget.setGlyph("player-stop")
                barWidget.setGlyphColor("primary")
                barWidget.setText(hm(session) .. " · " .. hm(today))
                barWidget.setTooltip({ { "Session", hm(session) }, { "Today", hm(today) }, { "Click", "stop tracking" } })
              elseif state == "idle" then
                barWidget.setGlyph("player-pause")
                barWidget.setGlyphColor("error")
                barWidget.setText("idle · " .. hm(today))
                barWidget.setTooltip({ { "Paused", "no input for the idle timeout" }, { "Today", hm(today) }, { "Click", "start tracking" } })
              elseif state == "stopped" then
                barWidget.setGlyph("player-play")
                barWidget.setGlyphColor("on_surface")
                barWidget.setText(hm(today))
                barWidget.setTooltip({ { "Today", hm(today) }, { "Click", "start tracking" } })
              else
                barWidget.setGlyph("clock")
                barWidget.setGlyphColor("on_surface")
                barWidget.setText("")
                barWidget.setTooltip({ { "Today", hm(today) }, { "Click", "open TopTracker" } })
              end
            end)
          end

          function update()
            noctalia.setUpdateInterval(5000)
            refresh()
          end

          function onClick()
            noctalia.runAsync(bar .. " toggle", function(result)
              if result.exitCode ~= 0 then
                noctalia.notifyError("TopTracker", result.stderr)
              end
              busy = false
              refresh()
            end)
          end
        '';
      };
    in
    {
      home.packages = [
        toptracker
        toptracker-bar
      ];

      # Needs the noctalia feature.
      programs.noctalia.settings = {
        plugins = {
          enabled = [ "nixfiles/toptracker" ];
          source = [
            {
              name = "nixfiles";
              kind = "path";
              location = "${plugins}";
              enabled = true;
            }
          ];
        };
        widget.toptracker.type = "nixfiles/toptracker:timer";
        bar.main.end = lib.mkBefore [ "toptracker" ];
      };
    };
}
