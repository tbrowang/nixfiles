# Boot, networking, user account and the base services every machine needs.
{ config, ... }:
let
  cfg = config.nixfiles;
in
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      boot.loader.systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      boot.loader.efi.canTouchEfiVariables = true;
      boot.kernelPackages = pkgs.linuxPackages_latest;
      boot.tmp.cleanOnBoot = true;
      boot.supportedFilesystems = [ "ntfs" ];

      networking.networkmanager.enable = true;
      networking.firewall.enable = true;

      users.users.${cfg.username} = {
        isNormalUser = true;
        description = cfg.fullName;
        shell = pkgs.zsh;
        extraGroups = [
          "wheel"
          "networkmanager"
          "video"
          "audio"
          "input"
        ];
        openssh.authorizedKeys.keys = cfg.sshKeys;
      };
      programs.zsh.enable = true;
      security.sudo.wheelNeedsPassword = true;

      services.fwupd.enable = true; # firmware updates
      services.fstrim.enable = true;
      services.udisks2.enable = true; # USB drives automount
      services.gvfs.enable = true;
      services.printing.enable = true;
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
      };
      zramSwap.enable = true;

      environment.systemPackages = with pkgs; [
        git
        vim
        wget
        curl
        file
        unzip
        zip
        usbutils
        htop
      ];
    };
}
