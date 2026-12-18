{ inputs, pkgs, ... }: {
  home = {
    packages = [
      (import inputs.nixpkgs-unstable {
        system = pkgs.stdenv.hostPlatform.system;
      }).llama-cpp-vulkan
    ];
    sessionVariables = {
      LLAMA_CACHE = "/data/llms/models";
    };
  };
  programs.nushell.shellAliases = {
    llama-start = ''
      ^llama-server ...[
            "--batch-size" "2048"
            "--cache-type-k" "q8_0"
            "--cache-type-v" "q8_0"
            "--ctx-size" "131072"
            "--fit" "on"
            "--flash-attn" "on"
            "--flash-attn" "on"
            "--host" "127.0.0.1"
            "--models-dir" "/data/llms/models"
            "--models-max" "1"
            "--models-memory-margin" "512"
            "--n-gpu-layers" "99"
            "--parallel" "1"
            "--port" "9999"
            "--threads" "6"
            "--ubatch-size" "512"
            "--jinja" ""
            "--load-mode" "mmap"
            "--lazy-mode" "on"
          ]
    '';
  };
}
