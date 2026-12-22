{
  lib,
  llama,
  pkgs,
  ...
}:
let
  models = lib.mapAttrsToList (ID: model: {
    id = ID;
    name = builtins.head (builtins.match ".*[/]([^/-]+).*" ID);
    contextWindow = model.ctx-size;
    maxTokens = 8192;
    reasoning = true;
    input = [ "text" ];
    cost = {
      input = 0;
      output = 0;
      cacheRead = 0;
      cacheWrite = 0;
    };
  }) llama.models;
  selection = builtins.toJSON (builtins.attrNames llama.models);
  config = builtins.toJSON {
    "$schema" = "https://pi.dev/schemas/models.schema.json";
    providers = {
      "llama-local" = {
        name = "llama-local";
        # baseUrl = "http://${llama.host}:${toString llama.port}/v1";
        baseUrl = "http://host.containers.internal:${toString llama.port}/v1";
        api = "openai-completions";
        apiKey = "llama.cpp";
        inherit models;
      };
    };
  };
  settings = builtins.toJSON {
    "$schema" = "https://pi.dev/schemas/settings.schema.json";
    defaultProvider = "llama-local";
    defaultThinkingLevel = "high";
    packages = [
      "npm:@dietrichgebert/ponytail"
      "npm:context-mode"
      "npm:modern-web-guidance"
      "npm:pi-web-access"
      "npm:agent-ste"
    ];
  };
  pi = {
    container = {
      name = "pi-sandbox";
      tag = "latest";
      image = pkgs.dockerTools.buildLayeredImage {
        name = pi.container.name;
        tag = pi.container.tag;
        contents = with pkgs; [
          bash
          cacert
          coreutils
          gnugrep
          gnutar
          gzip
          nodejs_26
        ];
        extraCommands = ''
          mkdir -p usr/bin
          ln -s ${lib.getExe' pkgs.coreutils "env"} usr/bin/env
        '';
        config = {
          WorkingDir = "/workspace";
          Env = [
            "HOME=/tmp"
            "PATH=${pkgs.nodejs_26}/bin:${pkgs.coreutils}/bin:/bin"
            "NODE_EXTRA_CA_CERTS=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
            "NODE_USE_SYSTEM_CA=1"
            "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
          ];
          Entrypoint = [ "${pkgs.nodejs_26}/bin/npx" ];
          Cmd = [
            "--yes"
            "@earendil-works/pi-coding-agent"
          ];
        };
      };
    };
  };
in
{
  home = {
    activation = {
      pi-purge = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if ${lib.getExe pkgs.podman} image exists localhost/${pi.container.name}:${pi.container.tag}; then
          ${lib.getExe pkgs.podman} image rm --force localhost/${pi.container.name}:${pi.container.tag} || true
        fi
      '';
    };
    file = {
      ".config/pi/models.json".text = config;
      ".config/pi/settings.json".text = settings;
    };
    packages = with pkgs; [
      pi-coding-agent
    ];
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

        let settingsDir = $"/tmp/pi-config-($nu.pid)"
        let settingsPath = ($settingsDir | path join "settings.json")
        mkdir $settingsDir
        cp $"($env.HOME)/.config/pi/models.json" $settingsDir
        let settings = (
          open $"($env.HOME)/.config/pi/settings.json"
          | upsert defaultModel $selected
        )
        $settings | to json | save --force $settingsPath

        let image = "${pi.container.image}"
        let imageExist = (
          ^podman image exists "${pi.container.name}:${pi.container.tag}"
          | complete
          | get exit_code
        ) == 0
        if not $imageExist {
          ^podman load --input $image
        }

        try {
          ^podman run ...[
            "--cap-drop=ALL"
            "--env" "HOME=/tmp"
            "--env" "PI_CODING_AGENT_DIR=/config"
            "--env" "PI_CODING_AGENT_SESSION_DIR=/tmp/sessions"
            "--interactive"
            "--network=pasta:--map-host-loopback,169.254.1.3"
            "--add-host" "host.containers.internal:169.254.1.3"
            "--pids-limit=512"
            "--pull=missing"
            "--read-only"
            "--rm"
            "--security-opt=no-new-privileges"
            "--tmpfs" "/tmp:rw,nosuid,nodev,size=1g,mode=1777"
            "--tmpfs" "/tmp/sessions:rw,nosuid,nodev,size=1g,mode=1777"
            "--tty"
            "--user" $"(^id -u | str trim):(^id -g | str trim)"
            "--userns=keep-id"
            "--volume" $"($env.PWD):/workspace:rw"
            "--volume" $"($settingsDir):/config:rw"
            "--workdir" "/workspace"
            "${pi.container.name}:${pi.container.tag}"
            ...$args
          ]
        } finally {
          rm -rf $settingsDir
        }
      }
    '';
    shellAliases = {
      pi = "pi-sandbox";
    };
  };
}
