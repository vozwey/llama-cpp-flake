{
  description = "llama.cpp: home-manager module with declarative router presets";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
  let
    module = { config, lib, pkgs, ... }:
      let
        cfg = config.services.llama-cpp;

        presetsFile = pkgs.writeText "llama-models.ini" (lib.generators.toINI { } cfg.settings);

        args = [
          "--host" cfg.host
          "--port" (toString cfg.port)
          "--models-preset" "${presetsFile}"
        ] ++ cfg.extraArgs;
      in
      {
        options.services.llama-cpp = {
          enable = lib.mkEnableOption "llama.cpp server in router mode (many models, one endpoint)";

          package = lib.mkOption {
            type = lib.types.package;
            default = pkgs.llama-cpp;
            defaultText = lib.literalExpression "pkgs.llama-cpp";
            description = "llama.cpp package. Uses your global cudaSupport if it is set.";
          };

          host = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1";
            description = "Address llama-server listens on.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 8080;
            description = "Port llama-server listens on.";
          };

          settings = lib.mkOption {
            type = with lib.types;
              attrsOf (attrsOf (oneOf [ bool int float str ]));
            default = { };
            example = lib.literalExpression ''
              {
                "*" = {
                  n-gpu-layers = 99;
                  flash-attn = "on";
                };
                qwen4 = {
                  hf = "user/Qwen4-35B-A3B-GGUF:Q4_K_M";
                  n-cpu-moe = 30;
                  ctx-size = 32768;
                };
              }
            '';
            description = ''
              Router presets. Each attribute is a model section, "*" applies to all of them.
              Keys are llama-server flag names without the leading dashes.
              Converted to an ini file automatically.
            '';
          };

          extraArgs = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            example = [ "--models-max" "1" "--jinja" ];
            description = "Extra llama-server arguments.";
          };

          environment = lib.mkOption {
            type = lib.types.attrsOf lib.types.str;
            default = { };
            description = "Extra environment variables for the service.";
          };
        };

        config = lib.mkIf cfg.enable {
          home.packages = [ cfg.package ];

          systemd.user.services.llama-cpp = {
            Unit = {
              Description = "llama.cpp server (router mode)";
              After = [ "network.target" ];
            };
            Service = {
              ExecStart = "${lib.getExe' cfg.package "llama-server"} ${lib.escapeShellArgs args}";
              Environment = lib.mapAttrsToList (k: v: "${k}=${v}") cfg.environment;
              Restart = "on-failure";
              RestartSec = 3;
            };
            Install.WantedBy = [ "default.target" ];
          };
        };
      };
  in {
    homeManagerModules.default = module;
    homeManagerModules.llama-cpp = module;
  };
}
