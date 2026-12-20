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
    jinja = true;
    models-dir = directory;
    models-max = 1;
    parallel = 1;
    threads = 6;
    threads-batch = 12;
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
      "unsloth/Qwen4-35B-A3B-GGUF:IQ3_S" = {
        batch-size = 512;
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        cpu-moe = true;
        ctx-size = 262144;
        flash-attn = "on";
        hf = "unsloth/Qwen4-35B-A3B-GGUF:UD-IQ3_S";
        image-max-tokens = 4096;
        image-min-tokens = 1024;
        lazy-mode = "on";
        load-mode = "auto";
        min-p = 0.01;
        moe-cache-mib = 4096;
        n-cpu-moe = 30;
        no-mmproj = true; # No vision
        override-tensor = "per_layer_token_embd=CPU";
        presence-penalty = 1.5;
        repeat-penalty = 1.0;
        spec-draft-n-max = 2;
        spec-type = "draft-mtp";
        temp = 1.0;
        top-k = 20;
        top-p = 0.95;
        ubatch-size = 512;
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
