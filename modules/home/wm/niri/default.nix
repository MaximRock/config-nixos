{
  config,
  lib,
  variables,
  inputs,
  ...
}:

with lib;

let
  cfg = config.modules.home.wm.niri;
  niriConfigDir = "${variables.basePathFilesDir}/modules/home/wm/niri/config";
  # Конфиг десктоп-шелла Noctalia (обои, бар и т.п.); правится через GUI → пишется в репо
  noctaliaConfigDir = "${variables.basePathFilesDir}/modules/home/wm/niri/noctalia";
in

{
  imports = [
    ../../desktop/wayland
  ];

  options.modules.home.wm.niri = {
    enable = mkEnableOption "niri Wayland compositor";
  };

  config = mkIf cfg.enable {
    modules.home = {
      desktop.wayland = {
        common.enable = true;
        fuzzel.enable = false;
        # Noctalia v5 (модуль programs.noctalia в modules/nixos/desktop/niri.nix)
        # заменяет waybar/mako/swaybg/swaylock/swayidle/wlogout — их модули удалены.
      };
    };

    xdg.configFile."niri/config.kdl" = {
      source = config.lib.file.mkOutOfStoreSymlink "${niriConfigDir}/config.kdl";
    };
    xdg.configFile."niri/input.kdl" = {
      source = config.lib.file.mkOutOfStoreSymlink "${niriConfigDir}/input.kdl";
    };
    xdg.configFile."niri/binds.kdl" = {
      source = config.lib.file.mkOutOfStoreSymlink "${niriConfigDir}/binds.kdl";
    };

    xdg.configFile."noctalia/templates.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${noctaliaConfigDir}/templates.toml";
    xdg.configFile."noctalia/templates/niri.kdl".source =
      config.lib.file.mkOutOfStoreSymlink "${noctaliaConfigDir}/templates/niri.kdl";
    xdg.configFile."noctalia/templates/wezterm.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${noctaliaConfigDir}/templates/wezterm.toml";
    xdg.configFile."noctalia/templates/fastfetch.jsonc".source =
      config.lib.file.mkOutOfStoreSymlink "${noctaliaConfigDir}/templates/fastfetch.jsonc";
    xdg.configFile."noctalia/templates/yazi-overrides.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${noctaliaConfigDir}/templates/yazi-overrides.toml";

    # Плагины mono-ascii (github:MaximRock/noctalia-mono-ascii): path-источник Noctalia —
    # симлинк на флейк-вход, подключается в settings.toml как [[plugins.source]] mono-ascii.
    xdg.configFile."noctalia/sources/mono-ascii".source =
      "${inputs.noctalia-mono-ascii}";

    # Конфиг Noctalia (обои, бар) — симлинк в репо, чтобы GUI-изменения сохранялись
    xdg.configFile."noctalia/settings.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${noctaliaConfigDir}/settings.toml";
  };
}
