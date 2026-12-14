# Out-of-memory handling and memory history.
# On 2026-12-14 the PC thrashed into zram for ~12 min and needed a hard reset:
# systemd-oomd was running but monitored no cgroups, so nothing got killed.
{
  flake.modules.nixos.memory = {
    # Let oomd act on every slice: kill the worst cgroup under sustained memory
    # pressure or when swap is nearly full, instead of freezing the desktop.
    systemd.oomd = {
      enable = true;
      enableRootSlice = true;
      enableSystemSlice = true;
      enableUserSlices = true;
    };

    # Per-cgroup memory/CPU/IO history, so the next stall shows its culprit:
    # `below replay -t "<time>"`.
    services.below.enable = true;
  };
}
