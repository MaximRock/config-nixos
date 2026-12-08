{ config, lib, ... }:

let
  cfg = config.modules.nixos.services.searx;
in
{
  options.modules.nixos.services.searx = {
    enable = lib.mkEnableOption "local SearXNG instance";
  };

  config = lib.mkIf cfg.enable {
    # Секрет sops хранится «голым» значением, а systemd EnvironmentFile ждёт KEY=VALUE.
    sops.templates."searx.env".content =
      "SEARXNG_SECRET=${config.sops.placeholder.SEARXNG_SECRET}";

    services.searx = {
      enable = true;
      openFirewall = false;
      environmentFile = config.sops.templates."searx.env".path;

      settings = {
        general.instance_name = "curio";

        server = {
          bind_address = "127.0.0.1";
          port = 8888;
          base_url = "http://127.0.0.1:8888/";
          secret_key = "$SEARXNG_SECRET";
          limiter = false;
        };

        engines = [
          {
            name = "bing";
            disabled = false;
          }
          {
            name = "brave";
            disabled = true;
          }
          {
            name = "duckduckgo";
            disabled = true;
          }
          {
            name = "startpage";
            disabled = true;
          }
        ];

        search.formats = [
          "html"
          "json"
        ];
      };
    };
  };
}
