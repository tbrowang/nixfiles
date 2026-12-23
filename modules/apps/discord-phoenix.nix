# Discord Phoenix: Discord's official native client (Rust, no Electron), in early
# access for full Nitro. Replaces Equibop, which was slower.
# Not in nixpkgs yet; once PR #600743 lands, use `pkgs.discord-phoenix` and delete
# `_discord-phoenix/`. Until then, `_discord-phoenix/update.sh` bumps the version.
{
  flake.modules.homeManager.discord-phoenix =
    { pkgs, ... }:
    {
      home.packages = [ (pkgs.callPackage ./_discord-phoenix/package.nix { }) ];
    };
}
