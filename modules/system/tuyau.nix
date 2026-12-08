# tuyau: PipeWire patchbay (graph editor + CLI) that keeps links and virtual devices
# declared in ~/.config/tuyau/config.toml. Adapted from Vincent-HD/.nixfiles.
{ inputs, ... }:
{
  flake.modules.homeManager.tuyau =
    { pkgs, ... }:
    {
      imports = [ inputs.tuyau.homeManagerModules.default ];

      programs.tuyau = {
        enable = true;
        # Upstream's prebuilt release binary, so the Rust workspace is never compiled here.
        package = inputs.tuyau.packages.${pkgs.stdenv.hostPlatform.system}.tuyau-bin;
        # `tuyau watch` as a user service: recreates saved links/devices when nodes appear.
        service.enable = true;

        # Discord gets its own sink, which EasyEffects listens to for music ducking
        # (easyeffects.nix). Vincent-HD/.nixfiles makes it a PipeWire loopback in
        # sound.nix; here tuyau creates it and forwards it to the current output.
        settings = {
          device = [
            {
              name = "communication_sink";
              description = "Communication sink";
              kind = "sink";
            }
          ];
          node = [
            {
              match = {
                application = "equibop";
                media-class = "Stream/Output/Audio";
              };
              alias = "Discord";
            }
          ];
          link = [
            {
              from = "communication_sink";
              to = "@default-sink@";
            }
            {
              from = "Discord";
              to = "communication_sink";
              exclusive = true; # drop the default-sink link WirePlumber makes
            }
          ];
        };
      };
    };
}
