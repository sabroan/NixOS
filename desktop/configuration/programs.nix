{ ... }: {
  imports = [
    ./programs/steam.nix
  ];
  programs = {
    command-not-found = {
      enable = false;
    };
    dconf = {
      enable = true;
    };
    nushell = {
      enable = true;
    };
  };
}
