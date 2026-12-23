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
    "tuyau"
    "remote-access"
    "wireguard"
    "rebuild-authorization"
    "memory"

    # Desktop
    "niri"
    "noctalia"
    "vicinae"
    "theme"

    # Apps
    "browser"
    "media"
    "discord-phoenix"
    "roblox"
    "easyeffects"
    "1password"
    "secret"
    "sunshine"
    "remote-desktop"
    "pen-dev"
    "toptracker"
    "doop"
    "autoclicker"

    # Development
    "shell"
    "git"
    "terminal"
    "coding"
    "neovim"
    "ai"
    "agents"
    "dshfiles"
    "notrecode"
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
        (
          { pkgs, config, ... }:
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
              # Whole-PC freeze ~1 s after the Ethernet link comes up (journal of
              # 2026-11-28). The B550-E's Intel I225-V (igc driver) is known to hang
              # Linux through PCIe power management; turn it off for every device.
              # The NVMe one is a precaution for the budget BIWIN drive.
              "pcie_aspm=off"
              "pcie_port_pm=off"
              "nvme_core.default_ps_max_latency_us=0"
            ];

            # I225-V: Energy-Efficient Ethernet is the other known trigger of its hangs.
            services.udev.extraRules = ''
              ACTION=="add", SUBSYSTEM=="net", DRIVERS=="igc", RUN+="${pkgs.ethtool}/bin/ethtool --set-eee $name eee off"
            '';

            # Motherboard RGB off. The B550-E's Aura USB controller (0b05:18f3) forgets
            # OpenRGB's setting on power loss, so apply it at every boot. Only the
            # board is targeted, not the ROG monitor's own Aura device.
            services.udev.packages = [ pkgs.openrgb ];
            environment.systemPackages = [ pkgs.openrgb ];
            systemd.services.motherboard-rgb-off = {
              description = "Turn off motherboard RGB";
              wantedBy = [ "multi-user.target" ];
              after = [ "systemd-udev-settle.service" ];
              serviceConfig.Type = "oneshot";
              path = [
                pkgs.openrgb
                pkgs.gnugrep
                pkgs.gnused
              ];
              script = ''
                dev=$(openrgb --noautoconnect --list-devices | grep -m1 -E '^[0-9]+: .*B550' | sed 's/:.*//')
                [ -n "$dev" ] || { echo "B550 Aura device not found"; exit 1; }
                openrgb --noautoconnect --device "$dev" --mode off
              '';
            };

            # GTX 1070 Founders Edition logo LED off. OpenRGB can't drive it; only the
            # NVIDIA driver's GPULogoBrightness can, through NV-CONTROL, which Xwayland
            # lacks. So start a throwaway headless Xorg on the card, set it, stop it.
            # Runs before the login screen, and not on switch (no target wants it).
            systemd.services.gpu-logo-off =
              let
                nvidia = config.hardware.nvidia.package;
                xorgConf = pkgs.writeText "gpu-logo-xorg.conf" ''
                  Section "Files"
                    ModulePath "${nvidia.bin}/lib/xorg/modules"
                    ModulePath "${nvidia}/lib/xorg/modules"
                    ModulePath "${pkgs.xorg.xorgserver}/lib/xorg/modules"
                  EndSection
                  Section "ServerFlags"
                    Option "AutoAddDevices" "false"
                    Option "AutoAddGPU" "false"
                  EndSection
                  Section "Device"
                    Identifier "gpu"
                    Driver "nvidia"
                    BusID "PCI:7:0:0"
                    Option "AllowEmptyInitialConfiguration" "true"
                    Option "UseDisplayDevice" "none"
                  EndSection
                  Section "Screen"
                    Identifier "screen"
                    Device "gpu"
                  EndSection
                '';
              in
              {
                description = "Turn off GPU logo LED";
                wantedBy = [ "display-manager.service" ];
                before = [ "display-manager.service" ];
                serviceConfig = {
                  Type = "oneshot";
                  TimeoutStartSec = 30;
                };
                script = ''
                  ${pkgs.xorg.xorgserver}/bin/Xorg :99 -config ${xorgConf} -logfile /run/gpu-logo-xorg.log \
                    -nolisten tcp -noreset -keeptty -novtswitch -sharevts &
                  x=$!
                  trap 'kill $x; wait $x || true' EXIT
                  for _ in $(seq 50); do [ -S /tmp/.X11-unix/X99 ] && break; sleep 0.2; done
                  ${nvidia.settings}/bin/nvidia-settings -c :99 -a GPULogoBrightness=0
                '';
              };

            # Debugging the first-boot freeze. Write logs to disk every second, so a
            # hard power-off doesn't lose them (default: every 5 minutes). Remove once stable.
            services.journald.settings.Journal.SyncIntervalSec = "1s";

            # Boot-menu entry "safe": same system without niri/greetd, plain text
            # login on tty1. SSH still works, so the desktop can be fixed remotely.
            specialisation.safe.configuration = {
              services.greetd.enable = lib.mkForce false;
            };
            # Boot-menu entry "nogpu": no NVIDIA/nouveau driver at all (basic EFI
            # framebuffer only), to test whether the GPU causes the hard freezes.
            specialisation.nogpu.configuration = {
              services.greetd.enable = lib.mkForce false;
              boot.initrd.kernelModules = lib.mkForce [ ];
              boot.kernelParams = [ "module_blacklist=nvidia,nvidia_drm,nvidia_modeset,nvidia_uvm,nouveau" ];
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

                # Monitors (`niri msg outputs`). Connector names follow the GPU port.
                programs.niri.settings.outputs = {
                  # Main: ASUS ROG XG27ACDNG, 1440p 180 Hz (DisplayPort).
                  "DP-2" = {
                    mode = {
                      width = 2560;
                      height = 1440;
                      refresh = 179.960;
                    };
                    position = {
                      x = 1440;
                      y = 0;
                    };
                    focus-at-startup = true;
                  };
                  # Second screen (HDMI), vertical, to the left and vertically
                  # centred: (1440 - 2560) / 2 = -560.
                  "HDMI-A-1" = {
                    transform.rotation = 90;
                    position = {
                      x = 0;
                      y = -560;
                    };
                  };
                };
              };
            };
          }
        )
      ]
      ++ halves nixos;
    };
}
