{ inputs, pkgs, ... }: {
  home = {
    packages = with pkgs; [
      # llama-cpp-vulkan
    ] ++ [
      (import inputs.nixpkgs-unstable { inherit (pkgs) system; }).llama-cpp-vulkan
    ];
    sessionVariables = {
      LLAMA_CACHE = "/data/llms/models";
    };
  };
}
