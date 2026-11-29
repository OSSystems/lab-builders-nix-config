# Claude Code and Codex with rtk, and instructions that tell them they run on
# a lab host.
{ inputs }:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  instructions = pkgs.concatText "instructions.md" [
    ./instructions.md
    (pkgs.writeText "separator" "\n")
    "${agents.rtk.src}/hooks/rtk-awareness-high.md"
  ];

  # Claude Code refuses `rtk git …` in a worktree-isolated subagent (cwd under
  # .claude/worktrees): its guard cannot prove where a git run behind an
  # unknown launcher lands. The hook drops the rewrite there.
  rtkClaudeHook = pkgs.writeShellApplication {
    name = "rtk-claude-hook";
    runtimeInputs = [
      pkgs.jq
      agents.rtk
    ];
    text = builtins.readFile ./rtk-claude-hook.sh;
  };

  # The agents write to their settings files, such as permission grants and
  # project trust, which a read-only symlink into the store forbids. Install a
  # copy, and replace it only when the Nix side changes.
  writableCopy =
    { source, target }:
    let
      marker = "${config.xdg.stateHome}/ai-agents/${baseNameOf target}";
    in
    ''
      if [ ! -f ${lib.escapeShellArg target} ] \
        || [ -L ${lib.escapeShellArg target} ] \
        || [ "$(readlink ${lib.escapeShellArg marker} 2>/dev/null)" != ${lib.escapeShellArg source} ]; then
        run rm -f ${lib.escapeShellArg target}
        run install -Dm600 ${lib.escapeShellArg source} ${lib.escapeShellArg target}
      fi
      run mkdir -p ${lib.escapeShellArg (dirOf marker)}
      run ln -sfn ${lib.escapeShellArg source} ${lib.escapeShellArg marker}
    '';

  claudeSettingsPath = "${config.programs.claude-code.configDir}/settings.json";
  # programs.codex keys its file relative to the home.
  codexConfigFile = ".codex/config.toml";

  secretPaths = [
    ".env*"
    "**/secrets/**"
    "**/*.pem"
    "**/*.key"
    "**/id_rsa"
    "**/id_ed25519"
  ];
in
{
  home = {
    packages = [
      agents.rtk
      pkgs.fd
      pkgs.jq
      pkgs.ripgrep
    ];

    file = {
      ${claudeSettingsPath}.enable = false;
      ${codexConfigFile}.enable = false;
      # Their context options take only a path or text, not a derivation.
      "${config.programs.claude-code.configDir}/CLAUDE.md".source = instructions;
      ".codex/AGENTS.md".source = instructions;
      ".codex/hooks.json".source = (pkgs.formats.json { }).generate "codex-hooks.json" {
        hooks.PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = "${lib.getExe agents.rtk} hook codex";
              }
            ];
          }
        ];
      };
    };

    activation.aiAgentsSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
      writableCopy {
        target = claudeSettingsPath;
        source = config.home.file.${claudeSettingsPath}.source;
      }
      + writableCopy {
        target = "${config.home.homeDirectory}/${codexConfigFile}";
        source = config.home.file.${codexConfigFile}.source;
      }
    );
  };
  programs = {
    claude-code = {
      enable = true;
      package = agents.claude-code;
      settings = {
        env = {
          CLAUDE_CODE_EXPERIMENTAL_CODE_MODE = "1";
          DISABLE_AUTOUPDATER = "1";
          DISABLE_INSTALLATION_CHECKS = "1";
        };

        # Each of these removes tool schemas that every request sends.
        disableClaudeAiConnectors = true;
        disableWorkflows = true;
        enableArtifact = false;
        disableRemoteControl = true;
        disableAgentView = true;
        todoFeatureEnabled = false;

        permissions = {
          allow = [
            "Read(**/.envrc)"
            "Edit(**/.envrc)"
            "Read(**/.env.example)"
            "Edit(**/.env.example)"
          ];
          deny = [
            # A bare tool name removes its schema, not only the call.
            "CronCreate"
            "CronDelete"
            "CronList"
            "DesignSync"
            "NotebookEdit"
            "PushNotification"
            "RemoteTrigger"
            "ReportFindings"
            "ScheduleWakeup"
            "SendFeedback"
          ]
          ++ lib.concatMap (path: [
            "Read(${path})"
            "Edit(${path})"
          ]) secretPaths;
        };

        hooks.PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = lib.getExe rtkClaudeHook;
              }
            ];
          }
        ];

        extraKnownMarketplaces = {
          ossystems-ai-plugins = {
            source = {
              source = "github";
              repo = "OSSystems/ai-plugins";
            };
            autoUpdate = true;
          };
          claude-plugins-official = {
            source = {
              source = "github";
              repo = "anthropics/claude-plugins-official";
            };
            autoUpdate = true;
          };
        };
      };
    };
    codex = {
      enable = true;
      package = agents.codex;
      settings.features.hooks = true;
    };

    # Sessions on these hosts, such as T3 Code's, have no SSH agent, so git
    # reaches GitHub over HTTPS with gh's login.
    gh = {
      enable = true;
      settings.git_protocol = "https";
      # Off because it writes gh's store path into the git config, which the
      # `repo` tool caches and keeps after garbage collection removes it. The
      # helper below runs gh by name instead.
      gitCredentialHelper.enable = false;
    };

    git = {
      enable = true;
      settings.credential =
        lib.genAttrs
          [
            "https://github.com"
            "https://gist.github.com"
          ]
          (_: {
            helper = [
              ""
              "!gh auth git-credential"
            ];
          });
    };
  };
}
