{ inputs, ... }:
{
  flake.modules.homeManager.browser =
    { pkgs, ... }:
    let
      helium = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default;
      desktop = "helium.desktop";
    in
    {
      home.packages = [ helium ];

      home.sessionVariables.BROWSER = "helium";

      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "text/html" = desktop;
          "application/pdf" = desktop;
          "x-scheme-handler/http" = desktop;
          "x-scheme-handler/https" = desktop;
          "x-scheme-handler/about" = desktop;
          "x-scheme-handler/unknown" = desktop;
        };
      };
    };
}
