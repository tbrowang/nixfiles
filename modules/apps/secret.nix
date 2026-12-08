# `secret` CLI (astahmer/secret-cli) backed by 1Password, so DSH's Secret
# Catalog can store and resolve `secret:ALIAS` references through `op`.
# Needs the "1password" feature with "Integrate with 1Password CLI" turned on.
{ inputs, ... }:
let
  secretFor = pkgs: pkgs.callPackage ./_secret/package.nix { };
in
{
  # `nix build .#secret` builds it as the user, without a rebuild.
  flake.packages.x86_64-linux.secret = secretFor inputs.nixpkgs.legacyPackages.x86_64-linux;

  flake.modules.homeManager.secret =
    { pkgs, lib, ... }:
    {
      home.packages = [ (secretFor pkgs) ];

      # The CLI writes aliases into this file, so seed it once instead of
      # linking a read-only store copy.
      home.activation.secretConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        config="$HOME/.config/secret/config.json"
        if [ ! -e "$config" ]; then
          run mkdir -p "$HOME/.config/secret"
          run install -m 600 /dev/stdin "$config" <<'EOF'
        {"backend":"1password","secrets":{}}
        EOF
        fi
      '';
    };
}
