# Silent boot with a Plymouth splash (vendor logo) instead of kernel logs.
# The boot menu is hidden: hold Space (or keep pressing it) while the PC starts
# to pick an older generation. Adapted from Christopher2K/nix-config.
{
  flake.modules.nixos.splash = {
    boot.plymouth = {
      enable = true;
      theme = "bgrt"; # motherboard / vendor logo + spinner
    };

    boot.consoleLogLevel = 3;
    boot.kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
      "vt.global_cursor_default=0"
    ];
    boot.loader.timeout = 0;
  };
}
