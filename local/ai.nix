# Local LLM runtime: Ollama as a system service (DynamicUser, state in
# /var/lib/ollama). API only on 127.0.0.1:11434.
{pkgs, ...}: {
  services.ollama = {
    enable = true;
    host = "127.0.0.1";
    port = 11434;
    # Intel iGPU, no CUDA/ROCm: the default package runs on the CPU.
    # Vulkan for the iGPU (experimental in Ollama), then also
    # OLLAMA_VULKAN = "1" in environmentVariables depending on the version:
    # package = pkgs.ollama-vulkan;
    # The default context of Ollama is too small for the system prompt and
    # tool definitions of an agent like Goose; truncated prompts break tool
    # calls. 16k keeps qwen3:30b-a3b (KV cache about 1.6 GB) within free RAM.
    environmentVariables.OLLAMA_CONTEXT_LENGTH = "16384";
    # Pulled by ollama-model-loader.service after the start, about 50 GB in
    # total. Excluded from the backup (local/patterns-system-nixos).
    loadModels = [
      "qwen3:30b-a3b" # main model, MoE, about 19 GB RAM
      "gpt-oss:20b" # main model, MoE, about 13 GB RAM
      "qwen3:8b" # allrounder
      "qwen3:4b" # fast model
      "gemma3:4b" # fast model, image input
      "qwen2.5-coder:7b" # code completion, FIM
    ];
  };

  # Goose: agent harness (CLI) on top of Ollama. Configured by environment
  # variables instead of a linked ~/.config/goose/config.yaml, because goose
  # writes that file itself (goose configure, extensions). Variables override
  # the file, so a different model is chosen per session:
  #   GOOSE_MODEL=qwen3:30b-a3b goose session
  # gpt-oss:20b as default: reliable tool calls and enough free RAM headroom.
  # gemma3 and qwen2.5-coder have no tool support in Ollama, unusable here.
  environment.systemPackages = [
    pkgs.goose-cli
    # Vibe: offline transcription with speaker diarization (pkgs/vibe.nix).
    # Independent of Ollama, runs whisper.cpp itself (CPU or Vulkan).
    pkgs.vibe
  ];
  environment.sessionVariables = {
    GOOSE_PROVIDER = "ollama";
    GOOSE_MODEL = "gpt-oss:20b";
    OLLAMA_HOST = "http://127.0.0.1:11434";
  };
}
