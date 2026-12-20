{ config, pkgs, ... }:
{
  home = {
    file.".config/opencode/opencode.json".text = builtins.toJSON {
      "$schema" = "https://opencode.ai/config.json";

      model = "llama.cpp/unsloth/Qwen4-35B-A3B-GGUF:IQ3_S";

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
            baseURL = "http://${config.services.llama.host}:${toString config.services.llama.port}/v1";
          };
          models = {
            "unsloth/Qwen4-35B-A3B-GGUF:IQ3_S" = {
              name = "Qwen4";
              modelID = "unsloth/Qwen4-35B-A3B-GGUF:IQ3_S";
              limit = {
                context = config.services.llama.models."unsloth/Qwen4-35B-A3B-GGUF:IQ3_S".ctx-size;
                output = 8192;
              };
            };
          };
        };
      };

      update = "disable";
    };
    packages = with pkgs; [
      opencode
    ];
  };
  programs.nushell.shellAliases = {
    opencode-sandbox = ''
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
        "--volume" $"($env.HOME)/.config/opencode/opencode.json:/tmp/opencode.json:ro"
        "--volume" $"($env.PWD):/workspace:rw"
        "--workdir" "/workspace"
        "ghcr.io/anomalyco/opencode:2.6.4"
      ]
    '';
  };
}
