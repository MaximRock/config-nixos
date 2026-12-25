{
  description = "NixOS configuration with Home Manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf = {
      url = "github:notashelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yandex-browser = {
      url = "github:miuirussia/yandex-browser.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    rime = {
      url = "github:lukasl-dev/rime";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-repo-navigator = {
      url = "github:MaximRock/nix-repo-navigator";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    happ-nix = {
      url = "github:MaximRock/happ-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dyad-nix = {
      url = "github:MaximRock/dyad-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mico = {
      url = "github:MaximRock/mico";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    strata-nix = {
      url = "github:MaximRock/strata-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tele = {
      url = "github:sorokin-vladimir/tele";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    antialgorithm = {
      url = "github:mankidev/antialgorithm";
      flake = false;
    };

    noctalia-mono-ascii = {
      url = "github:MaximRock/noctalia-mono-ascii";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      lib = import ./lib { inherit inputs; };
    in
    {
      nixosConfigurations = {
        nixos = lib.mkNixosConfiguration {
          hostName = "nixos";
          hostPath = ./hosts/nixos;
          llmBackend = "strata";
        };
        nixos-llama = lib.mkNixosConfiguration {
          hostName = "nixos";
          hostPath = ./hosts/nixos;
          llmBackend = "llama";
        };
      };
    };
}
