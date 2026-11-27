# Editors, runtimes and containers. Per-project toolchains should live in a
# flake / devenv / mise file + direnv, not here.
{ config, ... }:
let
  username = config.nixfiles.username;
in
{
  flake.modules.nixos.coding = {
    virtualisation.docker = {
      enable = true;
      autoPrune.enable = true;
    };
    users.users.${username}.extraGroups = [ "docker" ];

    # Docker containers using the GPU: `docker run --device nvidia.com/gpu=all …`
    hardware.nvidia-container-toolkit.enable = true;

    # Allow lots of file watchers (Vite, Next, IDEs).
    boot.kernel.sysctl."fs.inotify.max_user_watches" = 1048576;
  };

  flake.modules.homeManager.coding =
    { pkgs, ... }:
    {
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
        config.global.hide_env_diff = true;
      };

      programs.mise = {
        enable = true; # per-project node/python/… versions
        enableZshIntegration = true;
      };

      programs.neovim = {
        enable = true;
        defaultEditor = true;
        viAlias = true;
        vimAlias = true;
      };

      programs.zed-editor = {
        enable = true;
        extensions = [
          "nix"
          "toml"
        ];
      };

      programs.vscode.enable = true;

      home.packages = with pkgs; [
        # runtimes
        nodejs_22
        pnpm
        bun
        python3
        uv
        go
        rustup
        gcc
        gnumake

        # nix
        nil
        nixd
        nixfmt

        # containers
        docker-compose
        lazydocker

        # misc
        just
        devenv
      ];
    };
}
