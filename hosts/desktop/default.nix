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
            # Whole-PC freeze ~20-30 s after boot, desktop or not. Usual cause on
            # budget NVMe drives (BIWIN NV7400): the drive's power-saving states
            # (APST) and PCIe link power management. Remove once the cause is known.
            "nvme_core.default_ps_max_latency_us=0"
            "pcie_aspm=off"
          ];

          # Debugging the first-boot freeze. Write logs to disk every second, so a
          # hard power-off doesn't lose them (default: every 5 minutes). Remove once stable.
          services.journald.settings.Journal.SyncIntervalSec = "1s";

          # Boot-menu entry "safe": same system without niri/greetd, plain text
          # login on tty1. SSH still works, so the desktop can be fixed remotely.
          specialisation.safe.configuration = {
            services.greetd.enable = lib.mkForce false;
          };
          boot.loader.timeout = lib.mkForce 5;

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
