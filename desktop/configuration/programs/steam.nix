{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  state = "/nix/state/home";
  rsync = lib.getExe pkgs.rsync;
  flock = lib.getExe' pkgs.util-linux "flock";

  steamSync = pkgs.writeShellScript "steam-sync" ''
    set -euo pipefail

    source="$HOME/.local/share/Steam"
    target="${state}/''${HOME#/home/}/.local/share/Steam"

    rsync_flags=(
      --include='/appcache/'
      --include='/appcache/*.vdf'
      --exclude='/appcache/***'

      --exclude='/depotcache/'
      --exclude='/logs/'
      --exclude='/shader_cache*'

      --include='/steamapps/'
      --include='/steamapps/common/'
      --include='/steamapps/common/***'
      --include='/steamapps/compatdata/'
      --include='/steamapps/compatdata/***'
      --include='/steamapps/*.acf'
      --include='/steamapps/*.vdf'
      --exclude='/steamapps/***'
    )

    case "$1" in
      restore)
        mkdir -p "$source" "$target"

        if [ -d "$target/config" ]; then
          ${rsync} -a --delete "''${rsync_flags[@]}" "$target/" "$source/"
        fi
        ;;

      save)
        mkdir -p "$target"
        ${rsync} -a --delete "''${rsync_flags[@]}" "$source/" "$target/"
        rm -rf "$source"
        ;;
    esac
  '';
  steamSession = pkgs.writeShellScript "steam-session" ''
    set -euo pipefail

    exec 8>"$XDG_RUNTIME_DIR/steam-session-gate.lock"
    exec 9>"$XDG_RUNTIME_DIR/steam-session-active.lock"

    ${flock} -x 8
    systemctl --user start steam-sync.service
    ${flock} -s 9
    ${flock} -u 8

    cleanup() {
      local status=$?
      trap - EXIT

      ${flock} -u 9
      ${flock} -x 8

      if ${flock} -n -x 9; then
        systemctl --user stop steam-sync.service || true
        ${flock} -u 9
      fi

      ${flock} -u 8
      exit "$status"
    }

    trap cleanup EXIT
    trap 'exit 0' INT TERM HUP

    "$@"
  '';
  mkDispatcher =
    name: executable:
    pkgs.writeShellScriptBin name ''
      exec ${steamSession} ${executable} "$@"
    '';
in
{
  environment.systemPackages = [
    (lib.hiPrio (mkDispatcher "steam" (lib.getExe config.programs.steam.package)))
    (lib.hiPrio (mkDispatcher "protontricks" (lib.getExe' pkgs.protontricks "protontricks")))
  ];

  systemd.user.services.steam-sync = {
    description = "Persistent Steam storage synchronization";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      RequiresMountsFor = "/nix/state";
      ExecStart = "${steamSync} restore";
      ExecStop = "${steamSync} save";
    };
  };

  programs = {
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
    steam = {
      enable = true;
      extraCompatPackages = with inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}; [
        proton-cachyos-bin_x86_64_v3
        proton-ge-bin_edge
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
