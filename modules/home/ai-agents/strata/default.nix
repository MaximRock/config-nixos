# modules/home/ai-agents/strata/default.nix

{
  config,
  lib,
  pkgs,
  strata-nix,
  ...
}:

with lib;

let
  cfg = config.modules.home.strata;
in

{
  imports = [ strata-nix.homeModules.default ];

  options.modules.home.strata = {
    enable = mkEnableOption "Strata local inference engine";
  };

  config = mkIf cfg.enable {
    programs.strata = {
      enable = true;
      engines = with strata-nix.packages.${pkgs.stdenv.hostPlatform.system}; [
        strata-q4-lite-hip-rx6000
        strata-glimmer-hip-rx6000
      ];
    };
  };
}
