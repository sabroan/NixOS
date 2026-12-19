# https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
#
# https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF
# https://unsloth.ai/docs/models/qwen4
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  directory = "/data/llms/models";
  llama = inputs.llama-cpp.packages.${pkgs.stdenv.hostPlatform.system}.rocm;
  server = {
    batch-size = 512;
    cache-type-k = "q4_0";
    cache-type-v = "q4_0";
    cpu-moe = true;
    fit = "on";
    fit-target = 1024;
    flash-attn = "on";
    gpu-layers = "auto";
    jinja = true;
    lazy-mode = "on";
    load-mode = "mmap";
    models-dir = directory;
    models-max = 1;
    models-memory-margin = 1024;
    moe-cache-fit = true;
    parallel = 1;
    threads = 6;
    threads-batch = 6;
    ubatch-size = 256;
  };
  preset = pkgs.writeText "preset.ini" (
    ''
      version = 1
    ''
    + lib.generators.toINI { } ({ "*" = server; } // config.services.llama.models)
  );
in
{
  options.services.llama = {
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
  config.services.llama = {
    host = "127.0.0.1";
    port = 9999;
    models = {
      "unsloth/Qwen4-35B-A3B-GGUF:Q2_K_XL" = {
        ctx-size = 16384;
        hf = "unsloth/Qwen4-35B-A3B-GGUF:UD-Q2_K_XL";
        min-p = 0.0;
        override-tensor = "per_layer_token_embd=CPU";
        presence-penalty = 0.0;
        repeat-penalty = 1.0;
        spec-draft-n-max = 2;
        spec-type = "draft-mtp";
        temp = 1.0;
        top-k = 20;
        top-p = 0.95;
      };
    };
  };
  config = {
    home = {
      packages = [ llama ];
      sessionVariables = {
        LLAMA_CACHE = directory;
      };
    };
    programs.nushell.shellAliases = {
      llama-start = ''
        ^${lib.getExe' llama "llama-server"} ...[
          "--host" "${config.services.llama.host}"
          "--models-preset" "${preset}"
          "--port" "${toString config.services.llama.port}"
        ]
      '';
    };
  };
}
