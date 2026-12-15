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
    llama-start = "llama-server --models-dir '/data/llms/models' --models-max 1 --parallel 1 --models-memory-margin 256 --fit on --ctx-size 65536 --batch-size 512 --ubatch-size 128 --flash-attn on --cache-type-k q8_0 --cache-type-v q8_0 --threads 6 --jinja --host 127.0.0.1 --port 9999 --load-mode mmap --lazy-mode on";
  };
}
