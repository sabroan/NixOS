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
      nxpurge = "sudo nix-collect-garbage -d";
      nxedit = "code /etc/nixos";
      nxverify = "nix-store --verify --check-contents";
      tosleep = "systemctl suspend";
      llama-start = "llama-server --models-dir '/data/llms/models' --models-max 1 --parallel 1 --models-memory-margin 256 --fit on --ctx-size 65536 --batch-size 512 --ubatch-size 128 --flash-attn on --cache-type-k q8_0 --cache-type-v q8_0 --threads 6 --jinja --host 127.0.0.1 --port 9999 --load-mode mmap --lazy-mode on";
    };
  };
}
