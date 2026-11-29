{ inputs, pkgs, ... }: {
  programs = {
    command-not-found = {
      enable = false;
    };
    dconf = {
      enable = true;
    };
    gamemode = {
      enable = true;
      settings = {
        general = {
          softrealtime = "auto";
          renice = 10;
        };
        cpu = {
          apply_governor = "performance";
        };
      };
    };
    gamescope = {
      enable = true;
      capSysNice = false;
    };
    nushell = {
      enable = true;
    };
    steam = {
      enable = true;
      extraCompatPackages = [
        inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}.proton-cachyos-bin_x86_64_v3
        inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}.proton-ge-bin_edge
      ];
      gamescopeSession = {
        enable = true;
      };
      protontricks = {
        enable = true;
      };
    };
  };
}
