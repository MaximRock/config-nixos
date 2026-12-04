{
  config,
  lib,
  inputs,
  system,
  variables,
  ...
}:

with lib;

let
  cfg = config.modules.home.terminals.tele;
  package = inputs.tele.packages.${system}.default;
  base = "${variables.basePathFilesDir}/modules/home/terminals/tele";
in
{
  options.modules.home.terminals.tele = {
    enable = mkEnableOption "tele — Telegram TUI client";

    service = mkOption {
      type = types.bool;
      default = true;
      description = "Держать аккаунт через systemd user service (уведомления без окна)";
    };

    agentSkill = mkOption {
      type = types.bool;
      default = true;
      description = "Установить skill tele для opencode";
    };
  };

  config = mkIf cfg.enable {
    home.packages = [ package ];

    # Symlink на каталог, не на файл: tele пишет config.yml через tmp+rename,
    # rename уничтожил бы symlink на файл.
    xdg.configFile."tele".source =
      config.lib.file.mkOutOfStoreSymlink "${base}/config";

    systemd.user.services.tele = mkIf cfg.service {
      Unit.Description = "tele, the Telegram connection with no window";
      Service = {
        ExecStart = "${lib.getExe package} daemon --service";
        Restart = "always";
        RestartSec = 1;
      };
      Install.WantedBy = [ "default.target" ];
    };

    xdg.configFile."opencode/skills/tele/SKILL.md" = mkIf cfg.agentSkill {
      source = "${inputs.tele}/plugins/tele/skills/tele/SKILL.md";
    };
  };
}
