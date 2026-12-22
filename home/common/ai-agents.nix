# home/common/ai-agents.nix

{ llmBackend ? "strata", ... }:

let
  modulesHome = toString ../../modules/home;
in

{
  imports = [
    "${modulesHome}/ai-agents/aider"
    "${modulesHome}/ai-agents/koda"
    "${modulesHome}/ai-agents/opencode"
    "${modulesHome}/ai-agents/rime-mcp"
    "${modulesHome}/ai-agents/graft"
    "${modulesHome}/ai-agents/dsh"
    "${modulesHome}/ai-agents/updates"
    "${modulesHome}/ai-agents/ponytail"
    "${modulesHome}/ai-agents/nix-repo-navigator"
    "${modulesHome}/ai-agents/mico"
    "${modulesHome}/ai-agents/strata"
  ];
  programs.dyad.enable = true;
  modules.home = {
    aider.enable = false;
    koda.enable = false;
    opencode.enable = true;
    rime-mcp.enable = true;
    graft.enable = true;
    dsh.enable = true;
    npmUpdate.enable = true;
    ponytail.enable = true;
    nix-repo-navigator.enable = true;
    mico.enable = true;
    strata.enable = llmBackend == "strata";
  };
}
