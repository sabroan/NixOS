{ ... }: {
  imports = [
    ./services/lact.nix
    ./services/llama-cpp.nix
    ./services/pipewire.nix
  ];
  services = {
    avahi = {
      enable = false;
    };
    desktopManager = {
      gnome = {
        enable = true;
      };
    };
    displayManager = {
      gdm = {
        enable = true;
      };
    };
    fstrim = {
      enable = true;
    };
    gnome = {
      core-apps = {
        enable = false;
      };
      core-developer-tools = {
        enable = false;
      };
      # https://wiki.nixos.org/wiki/Secret_Service
      gnome-keyring = {
        enable = true;
      };
      gnome-online-accounts = {
        enable = false;
      };
      sushi = {
        enable = true;
      };
    };
    gvfs = {
      enable = true;
    };
    journald = {
      settings = {
        Journal = {
          Storage = "volatile";
          RuntimeMaxUse = "64M";
          SystemMaxUse = "64M";
          MaxRetentionSec = "1week";
        };
      };
    };
    orca = {
      enable = false;
    };
    power-profiles-daemon = {
      enable = true;
    };
    pulseaudio = {
      enable = false;
    };
    printing = {
      enable = false;
    };
    resolved = {
      enable = true;
    };
    speechd = {
      enable = false;
    };
    timesyncd = {
      enable = true;
      settings = {
        Time = {
          PollIntervalMinSec = 3600;
          PollIntervalMaxSec = 14400;
        };
      };
    };
  };
}
