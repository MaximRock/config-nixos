{ inputs, qtileEnable ? false }:

let
  inherit (inputs)
    nixpkgs-unstable
    yandex-browser
    nur
    rime
    ;

  lib = nixpkgs-unstable.lib;
  system = "x86_64-linux";

  # Точечные фиксы flaky-тестов python-пакетов.
  # Покрываем все три набора 3.13: python3Packages, python313Packages
  # и python3.pkgs (оттуда берёт qtile системный сервис:
  # mkPackageOption pkgs [ "python3" "pkgs" "qtile" ]).
  # Scope-override через packageOverrides НЕ меняет drv интерпретатора
  # (проверено: drvPath до/после одинаковый) — пересобираются только
  # чиненые пакеты и их reverse-зависимости, остальное из кэша.
  pyTestFixes = top: pyfinal: pyprev: {
    # qtile: nixpkgs nixos-26.05 пинит qtile 0.37.1 к wlroots_0_19, хотя код уже
    # требует API wlroots 0.20 (wlr_xcursor_image_get_buffer). Повторяем
    # апстрим-фикс из unstable. Убрать override wlroots, когда 26.05 заберёт фикс.
    # Касается всех потребителей pkgs.python3Packages.qtile (системный сервис,
    # VSCodium settings, nvf LSP), поэтому чинится здесь, а не точечно.
    # qtile: флейки-тест REPL-сервера в песочнице (ConnectionResetError).
    # Upstream отключил его в 0.37.0 ("Client disconnect prematurely")
    qtile = (pyprev.qtile.override { wlroots = top.wlroots_0_20; }).overrideAttrs (old: {
      disabledTests = old.disabledTests ++ [ "test_repl_server_executes_code" ];
    });
    # ipython: flaky pexpect-тест в песочнице: Could not terminate the child
    ipython = pyprev.ipython.overridePythonAttrs (old: {
      disabledTests = old.disabledTests ++ [ "test_where_erase_value" ];
    });
    # django: flaky perf-тест test_crafted_xml_performance;
    # runtests.py в installCheckPhase игнорирует disabledTests.
    django = pyprev.django.overridePythonAttrs (old: {
      doCheck = false;
      doInstallCheck = false;
    });
  };
in
lib.optionals qtileEnable [
  # Точечные python-фиксы (см. pyTestFixes выше), только для Qtile.
  (final: prev: {
    python3Packages = prev.python3Packages.override { overrides = pyTestFixes final; };
    python313Packages = prev.python313Packages.override {
      overrides = pyTestFixes final;
    };
    # Набор интерпретатора для системного сервиса qtile.
    python3 = prev.python3.override { packageOverrides = pyTestFixes final; };
  })
]
++ [
  # pkgs.yandex-browser.* — пакеты из флейка
  (final: prev: {
    yandex-browser = yandex-browser.packages.${system};
  })

  # Papirus: propagatedBuildInputs по умолчанию тянут .dev breeze/hicolor.
  # Нужны только .out для установки иконок.
  (final: prev: {
    papirus-icon-theme = prev.papirus-icon-theme.overrideAttrs (old: {
      propagatedBuildInputs = [
        prev.kdePackages.breeze-icons.out
        prev.hicolor-icon-theme.out
      ];
      # fixupPhase сканирует ~100k файлов и не завершается.
      dontFixup = true;
      postInstall = (old.postInstall or "") + ''
        mkdir -p $out/nix-support
        echo "${prev.kdePackages.breeze-icons.out} ${prev.hicolor-icon-theme.out}" > $out/nix-support/propagated-build-inputs
      '';
    });
  })

  # Внешние overlays
  nur.overlays.default
  rime.overlays.default
]
