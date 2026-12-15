{ ... }: {
  programs.nushell = {
    enable = true;
    loadSessionVariables = true;
    settings = {
      error_style = "short";
      show_banner = false;
      table = {
        mode = "none";
      };
      history = {
        path = null;
        max_size = 16;
        file_format = "sqlite";
        sync_on_enter = false;
        isolation = true;
        ignore_space_prefixed = true;
      };
    };
    shellAliases = {
      ".." = "cd ..";
      "~" = "cd ~";

      cp = "cp -i";
      mv = "mv -i";
      rm = "rm -i";

      nxupdate = "sudo nixos-rebuild switch --flake path:/etc/nixos";
      nxupgrade = "sudo sudo nix flake update --flake path:/etc/nixos";
      nxpurge = "sudo nix-collect-garbage -d";
      nxedit = "code /etc/nixos";
      nxverify = "nix-store --verify --check-contents";
      tosleep = "systemctl suspend";
    };
  };
}
