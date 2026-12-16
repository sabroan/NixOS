{ pkgs, ... }: {
  xdg = {
    desktopEntries = {
      protontricks = {
        name = "Protontricks";
        comment = "Manage Proton compatibility tools";
        exec = "protontricks --gui";
        icon = "input-gaming";
        categories = [ "Utility" ];
      };
    };
    portal = {
      config = {
        common = {
          default = [
            "gnome"
          ];
        };
      };
      enable = true;
      extraPortals = with pkgs; [
        xdg-desktop-portal-gnome
      ];
      xdgOpenUsePortal = true;
    };
  };
  home = {
    packages = with pkgs; [
      xdg-utils
    ];
  };
}
