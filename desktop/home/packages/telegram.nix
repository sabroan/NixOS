{ pkgs, ... }: {
  home = {
    packages = [ pkgs.telegram-desktop ];
    persistence = {
      "/nix/state" = {
        directories = [
          {
            directory = ".local/share/TelegramDesktop";
            mode = "0700";
          }
        ];
      };
    };
  };
}
