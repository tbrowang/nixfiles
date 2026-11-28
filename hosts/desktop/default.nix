# The desktop PC. Lists the features it uses; each name turns on the NixOS
# half and/or the Home Manager half defined in modules/**/<name>.nix.
{ inputs, config, ... }:
let
  inherit (inputs.nixpkgs) lib;
  nixos = config.flake.modules.nixos;
  hm = config.flake.modules.homeManager;
  username = config.nixfiles.username;

  features = [
    # System
    "base"
    "nix"
    "locale"
    "nvidia"
    "sound"
    "remote-access"
    "rebuild-authorization"

    # Desktop
    "niri"
    "noctalia"
    "vicinae"
    "theme"

    # Apps
    "browser"
    "media"
    "1password"
    "sunshine"
    "remote-desktop"

    # Development
    "shell"
    "git"
    "terminal"
    "coding"
    "neovim"
    "ai"
    "agents"
    "dshfiles"
  ];

  halves = ns: lib.concatMap (name: lib.optional (ns ? ${name}) ns.${name}) features;
  unknown = lib.filter (name: !(nixos ? ${name}) && !(hm ? ${name})) features;
in
{
  nixfiles = {
    username = "tbrowang";
    fullName = "tbrowang";
    sshKeys = [
      # Mac (~/.ssh/id_ed25519.pub)
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGWIVlJzo1hxUZmzgz9EOHHgVCXLDyW1erspLK+iXBpn"
    ];
  };

  flake.nixosConfigurations.desktop =
    assert lib.assertMsg (unknown == [ ]) "desktop: unknown features: ${toString unknown}";
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ./_hardware-configuration.nix
        inputs.home-manager.nixosModules.home-manager
        {
          networking.hostName = "desktop";
          nixpkgs.hostPlatform = "x86_64-linux";

          # Installed from WSL on Windows, which can't write UEFI boot entries.
          # systemd-boot also installs the fallback EFI/BOOT/BOOTX64.EFI, which the
          # BIOS lists as "UEFI OS" on the NixOS disk.
          boot.loader.efi.canTouchEfiVariables = lib.mkForce false;

          # Ryzen 5800X rebooted on its own in the installer: keep the CPU out of
          # deep idle states. Remove once the BIOS is updated and it stays stable.
          boot.kernelParams = [
            "processor.max_cstate=1"
            "idle=nomwait"
          ];

          # Version you first installed; never bump it, it is not an upgrade switch.
          system.stateVersion = "26.11";

          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "hm-backup";
            users.${username} = {
              imports = halves hm;
              home.username = username;
              home.homeDirectory = "/home/${username}";
              home.stateVersion = "26.11";
            };
          };
        }
      ]
      ++ halves nixos;
    };
}
