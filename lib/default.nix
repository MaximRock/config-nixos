{ inputs }:

let
  inherit (inputs)
    nixpkgs
    home-manager
    sops-nix
    nvf
    llm-agents
    nix-repo-navigator
    mico
    strata-nix
    ;

  system = "x86_64-linux";
  username = "max";
  qtileEnable = false;

  unstable = inputs.nixpkgs-unstable.legacyPackages.${system};

  overlays = import ./overlays.nix { inherit inputs qtileEnable; };

  variables = import ../home/common/var-default.nix { inherit username; };

  inherit (import ./qtile/theme.nix { inherit (nixpkgs) lib; })
    themeName
    themePresets
    activeTheme
    colors
    appThemeNames
    appColors
    appActiveThemes
    ;

  specialArgs = {
    inherit
      inputs
      system
      username
      qtileEnable
      variables
      nvf
      llm-agents
      nix-repo-navigator
      mico
      strata-nix
      overlays
      unstable
      themeName
      themePresets
      activeTheme
      colors
      appThemeNames
      appColors
      appActiveThemes
      ;
  };
in
{
  inherit
    system
    username
    variables
    specialArgs
    overlays
    unstable
    themeName
    themePresets
    activeTheme
    colors
    appThemeNames
    appColors
    appActiveThemes
    ;

  mkNixosConfiguration =
    { hostName, hostPath, llmBackend ? "strata" }:
    nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = specialArgs // {
        inherit hostName llmBackend;
      };
      modules = [
        sops-nix.nixosModules.sops
        (hostPath + /default.nix)
        ../modules/nixos
        home-manager.nixosModules.home-manager
        ../modules/nixos/home-manager.nix
        ({ ... }: {
          modules.nixos.llm.enable = llmBackend == "llama";
        })
      ];
    };
}
