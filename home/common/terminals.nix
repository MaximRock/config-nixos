# home/common/terminals.nix
{ ... }:

{
  imports = [
    ../../modules/home/terminals/wezterm
    ../../modules/home/terminals/yazi
    ../../modules/home/terminals/fastfetch
    ../../modules/home/terminals/herdr
    ../../modules/home/terminals/btop
    ../../modules/home/terminals/tele
  ];

  modules.home.terminals.wezterm = {
    enable = true;
  };

  modules.home.terminals.yazi = {
    enable = true;
  };

  modules.home.terminals.fastfetch = {
    enable = true;
  };

  modules.home.terminals.herdr = {
    enable = true;
  };

  modules.home.terminals.btop = {
    enable = true;
  };

  modules.home.terminals.tele = {
    enable = true;
  };
}
