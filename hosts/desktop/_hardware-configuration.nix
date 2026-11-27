# PLACEHOLDER — replace this whole file on the PC with:
#   nixos-generate-config --show-hardware-config > hosts/desktop/_hardware-configuration.nix
# (The leading `_` keeps import-tree from loading it as a flake module.)
#
# The values below only exist so the flake evaluates before install.
{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.kernelModules = [ "kvm-amd" ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/boot";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  hardware.cpu.amd.updateMicrocode = lib.mkDefault true;
}
