{
  flake.modules.nixos.nvidia =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # GTX 1070 (Pascal): NVIDIA dropped Pascal after the 580 driver branch, and the
      # open kernel module never supported it. The legacy 580 driver lags behind new
      # kernels, so use the LTS kernel instead of linuxPackages_latest.
      boot.kernelPackages = lib.mkForce pkgs.linuxPackages;

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        # nvidia-vaapi-driver (VA-API on NVDEC) is added by the NixOS nvidia module;
        # LIBVA_DRIVER_NAME below selects it. Pascal decodes H.264, HEVC, VP9, not AV1.
      };

      services.xserver.videoDrivers = [ "nvidia" ];

      hardware.nvidia = {
        modesetting.enable = true; # required for Wayland
        # Open kernel module needs RTX 20xx / GTX 16xx or newer.
        open = false;
        nvidiaSettings = true;
        # Saves VRAM to system memory on suspend so apps survive resume.
        powerManagement.enable = true;
        package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
      };

      boot.kernelParams = [ "nvidia-drm.fbdev=1" ];
      # Early KMS: the driver loads in initrd, so the boot splash and the
      # login screen come up at native resolution.
      boot.initrd.kernelModules = [
        "nvidia"
        "nvidia_modeset"
        "nvidia_uvm"
        "nvidia_drm"
      ];

      environment.sessionVariables = {
        LIBVA_DRIVER_NAME = "nvidia";
        GBM_BACKEND = "nvidia-drm";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
        NVD_BACKEND = "direct";
      };

      # niri on NVIDIA: without this the driver keeps a huge heap and niri can
      # eat several GB of VRAM. See niri wiki "Nvidia".
      environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
        builtins.toJSON {
          rules = [
            {
              pattern = {
                feature = "procname";
                matches = "niri";
              };
              profile = "Limit Free Buffer Pool On Wayland Compositors";
            }
          ];
          profiles = [
            {
              name = "Limit Free Buffer Pool On Wayland Compositors";
              settings = [
                {
                  key = "GLVidHeapReuseRatio";
                  value = 0;
                }
              ];
            }
          ];
        };

      environment.systemPackages = with pkgs; [
        nvtopPackages.nvidia
        libva-utils
        vulkan-tools
        pciutils
      ];
    };
}
