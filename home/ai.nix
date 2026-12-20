# Clients of the local Ollama service (local/ai.nix): Goose extensions,
# code completion with qwen2.5-coder in Zed and VS Code. Claude Code stays the
# agent in both editors (Zed: agent_servers.claude-acp, VS Code: extension
# anthropic.claude-code, both installed outside of Nix); it has no inline
# completion mode, so completion runs on Ollama only.
{
  config,
  lib,
  pkgs,
  ...
}: let
  ollamaUrl = "http://127.0.0.1:11434";
  completionModel = "qwen2.5-coder:7b";

  # Seed for ~/.config/goose/config.yaml. goose writes this file itself
  # (goose configure, extension toggles), so it is only created when missing
  # and never linked. Provider and model come from environment variables
  # (local/ai.nix). Few extensions on purpose: every tool definition costs
  # context and prompt time on the CPU.
  gooseSeed = pkgs.writeText "goose-config.yaml" ''
    extensions:
      developer:
        enabled: true
        type: platform
        name: developer
        display_name: Developer
        description: Write and edit files, and execute shell commands
        bundled: true
        available_tools: []
      todo:
        enabled: true
        type: platform
        name: todo
        display_name: Todo
        description: Enable a todo list for goose so it can keep track of what it is doing
        bundled: true
        available_tools: []
      lean-ctx:
        enabled: true
        type: stdio
        name: lean-ctx
        display_name: lean-ctx
        description: Compressed file reads, search and shell output
        cmd: ${config.home.profileDirectory}/bin/lean-ctx
        args: []
        envs: {}
        env_keys: []
        timeout: 300
        available_tools: []
  '';
in {
  home.activation.gooseConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    gooseCfg="${config.xdg.configHome}/goose/config.yaml"
    if [ ! -e "$gooseCfg" ]; then
      run mkdir -p "$(dirname "$gooseCfg")"
      run install -m 600 ${gooseSeed} "$gooseCfg"
    fi
  '';

  # Zed: the package comes from local/apps.nix. Mutable settings: these keys
  # are merged into settings.json on every activation, everything else stays
  # editable in Zed. disable_ai = false is required for edit predictions.
  programs.zed-editor = {
    enable = true;
    package = null;
    mutableUserSettings = true;
    userSettings = {
      disable_ai = false;
      features.edit_prediction_provider = "ollama";
      edit_predictions.ollama = {
        api_url = ollamaUrl;
        model = completionModel;
      };
    };
  };

  # VS Code: completion through the Continue extension. The extension dir
  # stays mutable, so the extensions installed by hand are kept. package is
  # needed here: Home Manager regenerates extensions.json with it. It is the
  # same store path as the system package in local/apps.nix.
  programs.vscode = {
    enable = true;
    package = pkgs.vscode;
    mutableExtensionsDir = true;
    profiles.default = {
      extensions = [pkgs.vscode-extensions.continue.continue];
      mutableUserSettings = true;
      userSettings."continue.telemetryEnabled" = false;
    };
  };

  # Continue only does autocomplete here; chat and agent stay with Claude Code.
  home.file.".continue/config.yaml".text = ''
    name: Local
    version: 1.0.0
    schema: v1
    models:
      - name: Qwen2.5-Coder 7B
        provider: ollama
        model: ${completionModel}
        apiBase: ${ollamaUrl}
        roles:
          - autocomplete
  '';
}
