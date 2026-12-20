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

  # Seed for Vibe's app_config.json (package in local/ai.nix). Vibe writes
  # this file itself (settings dialog, api.baseUrl while its API server runs,
  # recent languages), so like goose it is only created when missing and never
  # linked: an existing file is not touched by an activation or an update.
  # Left out on purpose, because Vibe generates them and this repo is public:
  # analytics_install_id, handoff.pairing (invitation token), recent languages.
  vibeSeed = (pkgs.formats.json {}).generate "vibe-app_config.json" {
    ai = {
      connection = {
        claudeApiKey = "";
        contextTokens = 65536;
        model = "qwen3:8b";
        ollamaBaseUrl = "http://localhost:11434";
        openaiApiKey = "";
        openaiBaseUrl = "https://api.openai.com/v1";
        platform = "ollama";
      };
      tasks = {
        dictation = {
          enabled = true;
          preset = "punctuation";
          prompt = "Output only the requested content. No introductions, explanations, or commentary.\n\nThis is dictated speech. Fix punctuation, capitalization and obvious speech-to-text mistakes. Keep every word and the original language; do not add, remove, translate, summarize or rephrase anything. Return the corrected text only.\n\n\"\"\"\n{text}\n\"\"\"";
        };
        summary = {
          autoOnFinish = true;
          enabled = true;
          preset = "summary";
          prompt = "Output only the requested content. No introductions, explanations, or commentary.\n\nWrite a concise summary of this transcript in {language} using markdown. Include:\n- A short overview paragraph\n- 3-5 key takeaways as bullet points\n- Action items as a checklist if there are any\n\n\"\"\"\n{transcript}\n\"\"\"";
        };
      };
    };
    "general.closeToTray" = true;
    "general.displayLanguage" = "de-DE";
    "general.firstRun" = false;
    "general.theme" = "light";
    "handoff.enabled" = false;
    "model.path" = "${config.xdg.dataHome}/github.com.thewh1teagle.vibe/whisper-large-v3-turbo.bin";
    "recording.meetingDetectionEnabled" = false;
    "transcript.exportOptions" = {
      content = "transcript";
      format = "pdf";
      showSpeakers = true;
      showTimestamps = true;
      theme = "light";
    };
    "transcription.autoExport" = {
      destination = "folder";
      enabled = true;
      folder = "${config.home.homeDirectory}/git/flatnotes-data/notes/transkripte";
      formats = ["vtt"];
      replace = false;
    };
    "transcription.modelOptions" = {
      beam_size = 5;
      best_of = 5;
      init_prompt = "";
      lang = "de";
      n_threads = 4;
      sampling_strategy = "beam search";
      temperature = 0;
      verbose = false;
      word_timestamps = false;
    };
    "transcription.recognizeSpeakers" = true;
    "transcription.stableTimestamps" = true;
  };
  vibeDir = "${config.xdg.configHome}/github.com.thewh1teagle.vibe";
in {
  home.activation.gooseConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    gooseCfg="${config.xdg.configHome}/goose/config.yaml"
    if [ ! -e "$gooseCfg" ]; then
      run mkdir -p "$(dirname "$gooseCfg")"
      run install -m 600 ${gooseSeed} "$gooseCfg"
    fi
  '';

  # Vibe settings: seed only when the file is missing, see vibeSeed.
  # Autostart: Vibe writes ~/.config/autostart/vibe.desktop itself with the
  # store path of .vibe-wrapped. That path dies with the next garbage
  # collection after an update, and it skips the wrapper (GStreamer plugin
  # path). Every activation points Exec at the stable profile path again;
  # the file stays Vibe's, so toggling autostart in Vibe keeps working.
  home.activation.vibeConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    vibeCfg="${vibeDir}/app_config.json"
    if [ ! -e "$vibeCfg" ]; then
      run mkdir -p "${vibeDir}"
      run install -m 644 ${vibeSeed} "$vibeCfg"
    fi
    vibeAutostart="${config.xdg.configHome}/autostart/vibe.desktop"
    if [ -f "$vibeAutostart" ] && [ ! -L "$vibeAutostart" ]; then
      run ${pkgs.gnused}/bin/sed -i -E \
        's|^Exec=/nix/store/[^ ]*/bin/\.?vibe(-wrapped)?( .*)?$|Exec=/run/current-system/sw/bin/vibe\2|' \
        "$vibeAutostart"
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
