# home/common/default.nix
{
  qtileEnable ? false,
  ...
}:

let
  modulesHome = toString ../../modules/home;
in

{
  # === Базовые модули ===
  imports = [
    ./base.nix
    ./packages.nix
    ./user.nix
    ./editors.nix
    ./terminals.nix
    ./ai-agents.nix
    ./wm.nix
    ./players.nix

    # === Ваши существующие модули из ./modules/ ===
    # Editors
    "${modulesHome}/editors/vscodium"
    "${modulesHome}/editors/vscodium/workspace-nix.nix"
    "${modulesHome}/editors"

    # Shell
    "${modulesHome}/shell/zsh"

    # Git
    "${modulesHome}/git"

    # Desktop
    "${modulesHome}/desktop/gtk"
    "${modulesHome}/desktop/picom"
    "${modulesHome}/desktop/rofi"
    "${modulesHome}/desktop/flameshot"
    "${modulesHome}/desktop/dunst"

    # Browsers
    "${modulesHome}/browsers/firefox/default.nix"

    # AI and agents
    #    "${modulesHome}/aider"
    #    "${modulesHome}/opencode"
    #    "${modulesHome}/rime-mcp"
    #    "${modulesHome}/koda"
  ];

  modules.home = {

    # Browsers
    browsers.firefox = {
      nighttab = true;
      chromeCss = false;
    };
    git.enable = true;

    flameshot.enable = false;
    dunst.enable = qtileEnable; # уведомления — Noctalia (niri)

    # AI and Agents
    #    koda.enable = true;
    #    aider.enable = true;
    #    opencode.enable = true;
    #    rime-mcp.enable = true;

    # Desktop
    gtk.enable = true;
    picom.enable = qtileEnable;

    # Shell
    zsh.enable = true;
  };
}
