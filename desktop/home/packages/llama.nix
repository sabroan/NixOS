{ inputs, pkgs, ... }: {
  home = {
    packages = [
      inputs.llama-cpp.packages.${pkgs.stdenv.hostPlatform.system}.vulkan
    ];
    sessionVariables = {
      LLAMA_CACHE = "/data/llms/models";
    };
  };
  programs.nushell.shellAliases = {
    llama-start = ''
      ^llama-server ...[
            "--batch-size" "512"
            "--cache-type-k" "q8_0"
            "--cache-type-v" "q8_0"
            "--ctx-size" "65536"
            "--fit" "on"
            "--flash-attn" "on"
            "--host" "127.0.0.1"
            "--jinja"
            "--lazy-mode" "on"
            "--load-mode" "mmap"
            "--models-dir" "/data/llms/models"
            "--models-max" "1"
            "--models-memory-margin" "512"
            "--n-gpu-layers" "99"
            "--parallel" "1"
            "--port" "9999"
            "--threads" "6"
            "--ubatch-size" "128"
          ]
    '';
  };
}
