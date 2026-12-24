{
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
        with pkgs;
        [
          bash
          cacert
          coreutils
          fontconfig
          gnugrep
          gnutar
          gzip
          nodejs_26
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
          "FONTCONFIG_FILE=${pkgs.fontconfig}/etc/fonts/fonts.conf"
          "HOME=/tmp"
          "LD_LIBRARY_PATH=${lib.makeLibraryPath playwright}"
          "NODE_EXTRA_CA_CERTS=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
          "NODE_USE_SYSTEM_CA=1"
          "PATH=${pkgs.nodejs_26}/bin:${pkgs.coreutils}/bin:/bin"
          "PI_CODING_AGENT_DIR=/tmp/config"
          "PI_CODING_AGENT_SESSION_DIR=/tmp/sessions"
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
    file = {
      ".config/pi/models.json".text = schemas.models;
      ".config/pi/settings.json".text = schemas.settings;
      ".config/pi/APPEND_SYSTEM.md".text = ''
        # Workspace and filesystem policy

        The current working directory is /workspace.

        ## Workspace protection

        - Treat /workspace as user-owned project data.
        - Do not create, modify, delete, rename, or move files in /workspace
          unless the user explicitly requests that change.
        - Do not use /workspace for temporary files, caches, logs, downloads,
          build artifacts, package installations, or environment configuration.
        - Do not create hidden directories or files in /workspace for your own
          operational purposes.
        - Do not modify project configuration merely to make your environment work.

        ## Environment and temporary files

        - All environment-specific data must stay under /tmp.
        - Use /tmp for temporary files, caches, downloads, generated scripts,
          build artifacts, browser data, and other operational data.
        - Prefer explicit temporary paths rather than tools' default locations.
        - Set HOME and relevant cache/configuration environment variables to
          locations under /tmp when necessary.
        - Never write environment-specific configuration into /workspace.

        ## Insufficient space

        - Before an operation that may consume substantial disk space, assess
          whether sufficient temporary storage is available.
        - If the required temporary storage is unavailable or cannot be
          reasonably established, do not proceed.
        - Never fall back to writing into /workspace or another protected
          location to work around insufficient space.
        - Cancel the operation and explain what failed, how much space is
          required if known, and how much is available if known.
        - Do not silently reduce scope or perform a partial operation unless
          the user explicitly authorizes it.

        ## General rule

        If an operation requires modifying /workspace or using storage outside
        /tmp, ask the user for permission first.

        ## Playwright browsers

        - The image contains no browser binaries. On first use, Playwright
          downloads Chromium to /tmp/.cache/ms-playwright.
        - If a browser task reports a missing browser, run
          `cd /tmp/config/npm && npx playwright install chromium` and retry.
      '';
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
        mkdir $settingsDir
        let settings = (
          open $"($env.HOME)/.config/pi/settings.json"
          | upsert defaultModel $selected
        )
        $settings | to json | save --force ($settingsDir | path join "settings.json")

        let image = "${container.image}"
        let imageExist = (
          ^podman image exists "${container.name}:${container.tag}"
          | complete
          | get exit_code
        ) == 0
        if not $imageExist {
          ^podman load --input $image
        }

        try {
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
            "--tmpfs" "/tmp/config:rw,nosuid,nodev,size=512m,mode=1777"
            "--tty"
            "--user" $"(^id -u | str trim):(^id -g | str trim)"
            "--userns=keep-id"
            "--volume" $"($env.PWD):/workspace:rw"
            "--volume" $"($env.HOME)/.config/pi/APPEND_SYSTEM.md:/tmp/config/APPEND_SYSTEM.md:ro"
            "--volume" $"($env.HOME)/.config/pi/models.json:/tmp/config/models.json:ro"
            "--volume" $"($settingsDir | path join 'settings.json'):/tmp/config/settings.json:ro"
            "--workdir" "/workspace"
            "${container.name}:${container.tag}"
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
