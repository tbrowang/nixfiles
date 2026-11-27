{
  flake.modules.nixos.locale = {
    time.timeZone = "Europe/Paris";

    i18n.defaultLocale = "en_US.UTF-8";
    # 24h clock, metric units, A4 paper, Monday-first weeks.
    i18n.extraLocaleSettings = {
      LC_TIME = "en_GB.UTF-8";
      LC_MEASUREMENT = "en_GB.UTF-8";
      LC_PAPER = "en_GB.UTF-8";
    };

    services.xserver.xkb = {
      layout = "us";
      variant = "altgr-intl"; # AltGr+e = é, AltGr+` then e = è, …
      options = "caps:escape";
    };
    console.useXkbConfig = true;
  };
}
