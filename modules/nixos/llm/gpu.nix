# modules/nixos/llm/gpu.nix
# Общий GPU-доступ для NixOS: нужен и Strata, и llama.cpp.
{ pkgs, lib, username ? "max", ... }:

{
  services.xserver.videoDrivers = lib.mkDefault [ "amdgpu" ];

  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.mesa ];
  };

  users.users.${username}.extraGroups = lib.mkAfter [
    "video"
    "render"
  ];
}
