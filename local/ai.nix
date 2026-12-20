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
    # Only one model resident at a time; on CPU the default is 3, and two
    # large models together fill the 30 GB RAM.
    environmentVariables.OLLAMA_MAX_LOADED_MODELS = "1";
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

  # Resource limits, so that Ollama and Vibe together cannot starve the
  # desktop (30 GB RAM, 16 threads, zram only). MemoryHigh throttles and
  # reclaims, MemoryMax ends in an OOM kill inside the unit instead of a
  # global one. 20G still holds qwen3:30b-a3b (18 GB) with its KV cache.
  # The lower CPUWeight and IOWeight give the session precedence under load.
  systemd.services.ollama.serviceConfig = {
    MemoryHigh = "18G";
    MemoryMax = "20G";
    MemorySwapMax = "4G";
    CPUQuota = "1200%";
    CPUWeight = 30;
    IOWeight = 30;
  };

  # Vibe runs in the user slice app-vibe.slice, whose limits cover the GUI
  # and the sidecar vibe-server (whisper-large-v3-turbo, diarization).
  # Two start paths lead there:
  # - Autostart: Vibe writes ~/.config/autostart/vibe.desktop itself, the
  #   generator makes app-vibe@autostart.service out of it. The drop-in moves
  #   it to the slice; its name sorts after uwsm's slice-tweak.conf, which
  #   sets Slice=app-graphical.slice.
  # - rofi drun: the desktop entry starts Vibe in a scope in the slice.
  # The drop-in comes from a package, because systemd.user.services with
  # overrideStrategy = "asDropin" names it overrides.conf, which sorts
  # before slice-tweak.conf.
  systemd.user.slices.app-vibe.sliceConfig = {
    MemoryHigh = "5G";
    MemoryMax = "6G";
    MemorySwapMax = "2G";
    CPUQuota = "800%";
    CPUWeight = 30;
    IOWeight = 30;
  };
  systemd.packages = [
    (pkgs.writeTextDir "lib/systemd/user/app-vibe@.service.d/zz-slice.conf" ''
      [Service]
      Slice=app-vibe.slice
    '')
  ];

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
    (pkgs.vibe.overrideAttrs (old: {
      postFixup =
        old.postFixup
        + ''
          substituteInPlace $out/share/applications/vibe.desktop \
            --replace-fail "Exec=vibe" \
            "Exec=${pkgs.systemd}/bin/systemd-run --user --scope --quiet --collect --slice=app-vibe.slice $out/bin/vibe"
        '';
    }))
  ];
  environment.sessionVariables = {
    GOOSE_PROVIDER = "ollama";
    GOOSE_MODEL = "gpt-oss:20b";
    OLLAMA_HOST = "http://127.0.0.1:11434";
  };
}
