{
  inputs,
  lib,
  llama,
  pkgs,
  ...
}:
let
  schemas = {
    models = builtins.toJSON {
      "$schema" = "https://pi.dev/schemas/models.schema.json";
      providers = {
        "llama-local" = {
          name = "llama-local";
          baseUrl = "http://host.containers.internal:${toString llama.port}/v1";
          api = "openai-completions";
          apiKey = "llama.cpp";
          models = lib.mapAttrsToList (ID: model: {
            id = ID;
            name = builtins.head (builtins.match ".*[/]([^/-]+).*" ID);
            contextWindow = model.ctx-size;
            maxTokens = model.ctx-size;
            reasoning = true;
            input = [
              "text"
              "image"
            ];
            cost = {
              input = 0;
              output = 0;
              cacheRead = 0;
              cacheWrite = 0;
            };
          }) llama.models;
        };
      };
    };
    settings = builtins.toJSON {
      "$schema" = "https://pi.dev/schemas/settings.schema.json";
      defaultProvider = "llama-local";
      defaultThinkingLevel = "high";
      packages = [
        "npm:@dietrichgebert/ponytail"
        "npm:agent-ste"
        "npm:context-mode"
        "npm:modern-web-guidance"
        "npm:pi-btw"
        "npm:pi-playwright"
        "npm:pi-subagents"
        "npm:pi-web-access"
      ];
    };
  };

  pi = pkgs.writeShellScriptBin "pi" ''
    dir="''${PI_CODING_AGENT_DIR:-/tmp/config}"
    mkdir -p "$dir"

    cp ${pkgs.writeText "models.json" schemas.models} "$dir/models.json"
    cp ${pkgs.writeText "settings.json" schemas.settings} "$dir/settings.json"

    fonts_conf=$(ls -d /nix/store/*-fontconfig*/etc/fonts/fonts.conf 2>/dev/null | head -n 1)
    if [ -n "$fonts_conf" ]; then
      export FONTCONFIG_FILE="$fonts_conf"
    fi

    exec ${lib.getExe' pkgs.nodejs_26 "npx"} --yes @earendil-works/pi-coding-agent "$@"
  '';
  playwright = with pkgs; [
    alsa-lib
    atk
    cairo
    cups
    dbus
    expat
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    libdrm
    libgbm
    libX11
    libxcb
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libxkbcommon
    libXrandr
    libxshmfence
    mesa
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    systemdLibs
    zlib
  ];
  container = {
    name = "pi-sandbox";
    tag = "latest";
    image = pkgs.dockerTools.buildLayeredImage {
      name = container.name;
      tag = container.tag;
      contents =
        (with pkgs; [
          bash
          cacert
          coreutils
          findutils
          fontconfig
          gawk
          gnugrep
          gnused
          gnutar
          gzip
          nodejs_26
        ])
        ++ [ pi ]
        ++ [
          pkgs.clang
          inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}.rustc_latest
        ]
        ++ playwright;
      extraCommands = ''
        mkdir -p usr/bin lib64
        ln -s ${lib.getExe' pkgs.coreutils "env"} usr/bin/env
        ln -s ${pkgs.glibc}/lib/ld-linux-x86-64.so.2 lib64/ld-linux-x86-64.so.2
      '';
      config = {
        WorkingDir = "/workspace";
        Env = [
          "HOME=/tmp"
          "LD_LIBRARY_PATH=${lib.makeLibraryPath playwright}"
          "NODE_EXTRA_CA_CERTS=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
          "NODE_USE_SYSTEM_CA=1"
          "PATH=${pkgs.nodejs_26}/bin:${pkgs.coreutils}/bin:/bin"
          "PI_CODING_AGENT_DIR=/tmp/config"
          "PI_CODING_AGENT_SESSION_DIR=/tmp/sessions"
          "PI_PLAYWRIGHT_ARTIFACTS=/tmp/pi-playwright"
          "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
        ];
        Entrypoint = [ (lib.getExe pi) ];
      };
    };
  };
  selection = builtins.toJSON (builtins.attrNames llama.models);
in
{
  home = {
    activation = {
      pi-purge = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if ${lib.getExe pkgs.podman} image exists localhost/${container.name}:${container.tag}; then
          ${lib.getExe pkgs.podman} image rm --force localhost/${container.name}:${container.tag} || true
        fi
      '';
    };
  };
  programs.nushell = {
    extraConfig = ''
      def pi-sandbox [...args: string] {
        let models = ${selection}
        let selected = match ($models | length) {
          0 => { error make {msg: "No models configured"} }
          1 => { $models | first }
          _ => { $models | input list "Select model" }
        }
        if ($selected | is-empty) {
          return
        }

        ^podman image rm --force localhost/${container.name}:${container.tag}
        ^podman load --input "${container.image}"

        ^podman run ...[
          "--add-host" "host.containers.internal:169.254.1.3"
          "--cap-drop=ALL"
          "--interactive"
          "--network=pasta:--map-host-loopback,169.254.1.3"
          "--pids-limit=512"
          "--pull=missing"
          "--read-only"
          "--rm"
          "--security-opt=no-new-privileges"
          "--tmpfs" "/tmp:rw,nosuid,nodev,size=2g,mode=1777"
          "--tty"
          "--user" $"(^id -u | str trim):(^id -g | str trim)"
          "--userns=keep-id"
          "--volume" $"($env.PWD):/workspace:rw"
          "--workdir" "/workspace"
          "localhost/${container.name}:${container.tag}"
          "--model" $selected
          ...$args
        ]
      }
    '';
    shellAliases = {
      pi = "pi-sandbox";
    };
  };
}
