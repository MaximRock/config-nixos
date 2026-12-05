{ pkgs, unstable, ... }:

{
  # Модуль programs.noctalia есть только в nixpkgs-unstable (в stable 26.05 — лишь сам пакет).
  # Импортируем модуль из уже подключённого unstable-инпута, без нового флейк-инпута.
  imports = [
    "${unstable.path}/nixos/modules/programs/wayland/noctalia.nix"
  ];

  programs.niri.enable = true;
  programs.niri.useNautilus = true;
  services.gvfs.enable = true;

  xdg.mime.defaultApplications."inode/directory" = "org.gnome.Nautilus.desktop";

  # Десктоп-шелл Noctalia v5 (пакет pkgs.noctalia из stable 26.05)
  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
  };

  # foot — терминал для заставки-«матрицы» (и для бинда Mod+T); neo — эффект digital rain
  # ddcutil — яркость внешнего монитора по DDC/CI (использует Noctalia)
  environment.systemPackages = [ pkgs.xwayland-satellite pkgs.foot pkgs.neo pkgs.bibata-cursors pkgs.ddcutil pkgs.nautilus ];

  # i2c-dev → /dev/i2c-* для DDC/CI; доступ по ACL пользователю локальной сессии
  hardware.i2c.enable = true;

  # Тема курсора мыши (пакет → /run/current-system/sw/share/icons; env — для xwayland и GTK до запуска niri)
  environment.variables = {
    XCURSOR_THEME = "Bibata-Modern-Ice";
    XCURSOR_SIZE = "24";
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-wlr
    ];
    configPackages = [ pkgs.niri ];
  };

  systemd.user.services.niri.serviceConfig.Environment = [
    "NIXOS_OZONE_WL=1"
    "XDG_CURRENT_DESKTOP=niri"
  ];
}
