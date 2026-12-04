{ config, pkgs, lib, ... }:

let
  terminalLib = import ../lib.nix { inherit pkgs lib; };
  cfg = config.modules.home.terminals.fastfetch;
  logoFile = ./logo3.png;
in

{
  options.modules.home.terminals.fastfetch =
    terminalLib.mkTerminalOptions "fastfetch" pkgs.fastfetch;

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    xdg.configFile."fastfetch/logo.png".source = logoFile;
  };
}
