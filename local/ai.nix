# Local LLM runtime: Ollama as a system service (DynamicUser, state in
# /var/lib/ollama). API only on 127.0.0.1:11434.
{pkgs, ...}: {
  services.ollama = {
    enable = true;
    host = "127.0.0.1";
    port = 11434;
    # Intel iGPU, no CUDA/ROCm: the default package runs on the CPU.
    # Vulkan for the iGPU (experimental in Ollama), then also
    # environment.OLLAMA_VULKAN = "1" depending on the version:
    # package = pkgs.ollama-vulkan;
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
}
