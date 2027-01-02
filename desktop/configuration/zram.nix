{ ... }: {
  zramSwap = {
    algorithm = "zstd";
    enable = false;
    memoryPercent = 5;
  };
}
