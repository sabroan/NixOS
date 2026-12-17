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
            "--models-dir" "/data/llms/models"
            "--models-max" "1"
            "--parallel" "1"
            "--models-memory-margin" "512"
            "--threads" "6"
            "--host" "127.0.0.1"
            "--port" "9999"
            "--ctx-size" "128000"
            "--flash-attn" "on"
            "--cache-type-k" "q8_0"
            "--cache-type-v" "q8_0"
            "--batch-size" "2048"
            "--ubatch-size" "512"
            "--n-gpu-layers" "99"
          ]
    '';
  };
}
