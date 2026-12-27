{ ... }: {
  zramSwap = {
    algorithm = "zstd";
    enable = true;
    memoryPercent = 5;
  };
}
