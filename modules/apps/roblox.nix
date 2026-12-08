{
  flake.modules.nixos.roblox = {
    services.flatpak.enable = true;
  };

  flake.modules.homeManager.roblox =
    { pkgs, ... }:
    {
      # Sober is distributed through Flathub. Download it on first launch so
      # rebuilding the system doesn't depend on a mutable Flatpak remote.
      home.packages = [
        (pkgs.writeShellApplication {
          name = "roblox";
          runtimeInputs = [ pkgs.flatpak ];
          text = ''
            app=org.vinegarhq.Sober
            if ! flatpak info --user "$app" >/dev/null 2>&1; then
              flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
              flatpak install --user --noninteractive flathub "$app"
            fi
            exec flatpak run --user "$app" "$@"
          '';
        })
      ];

      xdg.desktopEntries.roblox = {
        name = "Roblox";
        comment = "Play Roblox with Sober";
        exec = "roblox";
        icon = "applications-games";
        categories = [ "Game" ];
        terminal = false;
      };
    };
}
