# modules/nixos/common/default.nix
# Агрегатор общих NixOS-модулей (по аналогии с home/common/default.nix)
# Здесь же включается/выключается LLM-модуль (llama.cpp, ROCm).
{ config, lib, ... }:

{
  imports = [
    ./base.nix
    ./packages.nix
    ./user.nix
    ../llm/gpu.nix
    ../llm
  ];

  options.modules.nixos.llm.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Включить ROCm и llama.cpp (профиль nixos-llama)";
  };
}
