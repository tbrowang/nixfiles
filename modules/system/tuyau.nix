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
              # Discord Phoenix (discord-phoenix.nix). Its mic stream shares the
              # application name, so match the playback node only.
              match = {
                name = "discord-playback";
                media-class = "Stream/Output/Audio";
              };
              alias = "Discord playback";
            }
          ];
          link = [
            {
              from = "communication_sink";
              to = "@default-sink@";
            }
            {
              # Not plain "Discord": that also matches Phoenix's mic stream by
              # application name and plays your own voice back to you.
              from = "Discord playback";
              to = "communication_sink";
              exclusive = true; # drop the default-sink link WirePlumber makes
            }
          ];
        };
      };
    };
}
