# modules/nixos/llm/default.nix
# ROCm + llama.cpp для AMD RX 6600 (gfx1032 → gfx1030)
# Включение/выключение: modules.nixos.llm.enable в modules/nixos/common/default.nix
{
  config,
  pkgs,
  lib,
  unstable,
  ...
}:

let
  llama-cpp-rocm = unstable.llama-cpp.override {
    rocmSupport = true;
    cudaSupport = false;
    metalSupport = false;
    blasSupport = true;
  };

  rocmEnv = pkgs.symlinkJoin {
    name = "rocm-combined";
    paths = with unstable.rocmPackages; [
      clr
      clr.icd
      rocblas
      hipblas
    ];
  };
in
lib.mkIf config.modules.nixos.llm.enable {
  # Драйвер AMD
  services.xserver.videoDrivers = lib.mkDefault [ "amdgpu" ];

  # Графический стек и ROCm
  hardware.graphics = {
    enable = true;
    enable32Bit = false;
    extraPackages = [
      unstable.rocmPackages.clr
      unstable.rocmPackages.clr.icd
      unstable.rocmPackages.rocblas
      unstable.rocmPackages.hipblas
      pkgs.mesa
    ];
  };

  # ROCm хардкодит пути в /opt/rocm
  systemd.tmpfiles.rules = [
    "L+ /opt/rocm - - - - ${rocmEnv}"
  ];

  # Доступ к GPU (/dev/kfd, /dev/dri)
  users.users.max.extraGroups = lib.mkAfter [
    "video"
    "render"
  ];

  # Маскируем RX 6600 (gfx1032) под поддерживаемый gfx1030
  environment.variables = {
    HSA_OVERRIDE_GFX_VERSION = "10.3.0";
    ROCM_PATH = "/opt/rocm";
  };

  # llama.cpp с ROCm и утилиты диагностики
  environment.systemPackages = [
    llama-cpp-rocm
    unstable.rocmPackages.rocminfo
  ];
}