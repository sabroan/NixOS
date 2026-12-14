{ pkgs, ... }: {
  home = {
    packages = with pkgs; [
      llama-cpp-vulkan
    ];
    sessionVariables = {
      LLAMA_CACHE = "/data/llms/models";
    };
  };
}
