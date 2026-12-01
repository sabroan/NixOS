{ pkgs, ... }: {
  home = {
    packages = [ pkgs.telegram-desktop ];
    persistence = {
      "/nix/state" = {
        directories = [
          {
            directory = ".local/share/TelegramDesktop/tdata/D877F783D5D3EF8C";
            mode = "0700";
          }
        ];
        files = [
          ".local/share/TelegramDesktop/tdata/D877F783D5D3EF8Cs"
          ".local/share/TelegramDesktop/tdata/key_datas"
          ".local/share/TelegramDesktop/tdata/settingss"
        ];
      };
    };
  };
}
