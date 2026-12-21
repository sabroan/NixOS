{
  lib,
  llama,
  pkgs,
  ...
}:
let
  models = lib.mapAttrs (ID: model: {
    name = builtins.head (builtins.match ".*[/]([^/-]+).*" ID);
    modelID = ID;
    limit = {
      context = model.ctx-size;
      output = 8192;
    };
  }) llama.models;
  selection = builtins.toJSON (builtins.attrNames llama.models);
in
{
  home = {
    file = {
      ".config/opencode/opencode.json".text = builtins.toJSON {
        "$schema" = "https://opencode.ai/config.json";
        permissions = [
          {
            action = "*";
            resource = "*";
            effect = "ask";
          }
          {
            action = "read";
            resource = "*";
            effect = "allow";
          }
          {
            action = "edit";
            resource = "*";
            effect = "ask";
          }
          {
            action = "shell";
            resource = "*";
            effect = "deny";
          }
          {
            action = "external_directory";
            resource = "*";
            effect = "deny";
          }
          {
            action = "webfetch";
            resource = "*";
            effect = "ask";
          }
          {
            action = "websearch";
            resource = "*";
            effect = "ask";
          }
        ];
        providers = {
          "llama.cpp" = {
            name = "llama.cpp";
            package = "@opencode/ai/providers/openai-compatible";
            settings = {
              baseURL = "http://${llama.host}:${toString llama.port}/v1";
            };
            inherit models;
          };
        };
        update = "disable";
      };
    };

    packages = with pkgs; [
      opencode
    ];
  };

  programs.nushell = {
    extraConfig = ''
      def opencode-sandbox [...args: string] {
        let models = ${selection}
        let selected = ($models | input list "Select model")

        if ($selected | is-empty) {
          return
        }

        let config = (
          open ~/.config/opencode/opencode.json
          | upsert model $"llama.cpp/($selected)"
          | to json
        )

        let configPath = ($"/tmp/opencode-($nu.pid).json")

        $config | save --force $configPath

        ^podman run ...[
          "--cap-drop=ALL"
          "--env" "HOME=/tmp"
          "--env" "OPENCODE_CONFIG=/tmp/opencode.json"
          "--env" "XDG_CONFIG_HOME=/tmp"
          "--interactive"
          "--network=host"
          "--pids-limit=512"
          "--pull=missing"
          "--read-only"
          "--rm"
          "--security-opt=no-new-privileges"
          "--tmpfs" "/tmp:rw,nosuid,nodev,size=1g,mode=1777"
          "--tmpfs" "/tmp/opencode:rw,nosuid,nodev,size=1g,mode=1777"
          "--tty"
          "--user" $"(^id -u | str trim):(^id -g | str trim)"
          "--userns=keep-id"
          "--volume" $"($configPath):/tmp/opencode.json:ro"
          "--volume" $"($env.PWD):/workspace:rw"
          "--workdir" "/workspace"
          "ghcr.io/anomalyco/opencode:2.6.4"
          ...$args
        ]

        rm $configPath
      }
    '';
  };
}
