# https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  directory = "/data/llms/models";
  package = inputs.llama-cpp.legacyPackages.${pkgs.stdenv.hostPlatform.system}.llamaPackagesRocm;
  llama = package.llama-cpp.override { rocmGpuTargets = "gfx1101"; };
  server = {
    jinja = true;
    models-dir = directory;
    models-max = 1;
    parallel = 1;
    sleep-idle-seconds = 60;
    threads = 6;
    threads-batch = 12;
  };
  models = {
    # https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF
    "ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF" = {
      batch-size = 512;
      cache-type-k = "q8_0";
      cache-type-v = "q8_0";
      cpu-moe = false;
      ctx-size = 65536;
      flash-attn = "on";
      image-max-tokens = 4096;
      image-min-tokens = 1024;
      lazy-mode = "on";
      load-mode = "none";
      min-p = 0.05;
      mmproj = "${directory}/Qwen4/mmproj-Qwen4-35B-A3B-BF16.gguf";
      model = "${directory}/Qwen4/Qwen4-35B-A3B-GSQ-RCO-IQ3_XXS-00001-of-00002.gguf";
      moe-cache-fit = true;
      n-cpu-moe = 24;
      n-gpu-layers = "all";
      no-mmproj = false;
      override-tensor = "per_layer_token_embd=CPU";
      presence-penalty = 0.5;
      repeat-penalty = 1.0;
      shard = "${directory}/Qwen4/Qwen4-35B-A3B-ngram-BF16.gguf";
      spec-draft-n-max = 3;
      spec-type = "draft-mtp";
      temp = 1.0;
      top-k = 20;
      top-p = 0.95;
      ubatch-size = 128;
    };
  };
  preset = pkgs.writeText "preset.ini" (
    ''
      version = 1
    ''
    + lib.generators.toINI { } ({ "*" = server; } // models)
  );
in
{
  options.llama = {
    host = lib.mkOption {
      type = lib.types.str;
    };
    port = lib.mkOption {
      type = lib.types.port;
    };
    models = lib.mkOption {
      default = { };
      type = lib.types.attrsOf (lib.types.attrs);
    };
  };
  config = {
    environment.sessionVariables = {
      LLAMA_CACHE = directory;
    };
    llama = {
      host = "127.0.0.1";
      inherit models;
      port = 9999;
    };
    services.llama-cpp = {
      enable = true;
      package = llama;
      settings = {
        host = "127.0.0.1";
        port = 9999;
        models-preset = preset;
      };
    };
    systemd.services.llama-cpp = {
      serviceConfig = {
        MemoryAccounting = true;
        MemoryHigh = "26G";
        MemoryMax = "28G";
        MemorySwapMax = "0";
        Restart = "on-failure";
        RestartSec = lib.mkForce "5s";
      };
      startLimitBurst = 3;
      startLimitIntervalSec = 60;
    };
  };
}
