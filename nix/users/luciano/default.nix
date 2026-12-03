{ inputs, pkgs, ... }:

let
  # Pin the Gerrit host key; new keys still go to ~/.ssh/known_hosts.
  ossystemsKnownHosts = "~/.ssh/known_hosts ${pkgs.writeText "ossystems-known-hosts" ''
    code.ossystems.com.br ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEuYMEsxb/vUK2pjKNGUxC8IOybodwNPxvPLWyDSPYAz
    [code.ossystems.io]:29418 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEuYMEsxb/vUK2pjKNGUxC8IOybodwNPxvPLWyDSPYAz
  ''}";
in
{
  users.users.luciano = {
    description = "Luciano Dittgen";

    isNormalUser = true;
    extraGroups = [
      "docker"
      "wheel"
    ];

    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC7/YBWZFreiTQDgb++49H6087Uy6iSJ/VFJRrXUc+O7DfsV7K35aWQE10K7lAurL0m8c//mMADxoUsGLef/cF2jO/UOcQD4lnsmU2uQXubJ0QLDKykMDwp+wgXTdfWFQwM4wpqJSvRnobMbgpep1xmaZetng62XMg4BKj8Le62oE+owtLVj7Vkn010HVnkbThBzyhTYLCtq8HNrFz5BGpDCO8LGGCzyTIXoX+ilepiMy64UhdX+kzZ0zcWl5tjOWyjV+4wP2U6xCIZys4q6IohPq9bqRnRzpPNqLdgrCaLPDAuCAO3ye9P9XONF7ZVFdaba+n39Y10FE8lu2Y4tZgGzVTkugrd6t01w76FnJx6hPHhkhW7fIe6SM2WQLQ8ViHh9sblFmRYSCTpEZYyiU8+FJqSrL6k+c/hBohg5yh8knUih932N+cpQUnVfgVW1JteC9GKwoKFFmAeAKTxzbbHtxiQ1SKw4Ya0VpAxIHP3nszvkKKO708SQsbo7sFDzwBesAntLqhIMcLtDZAQ34PbqDm6WY0SZA/EmTfQeRA8fpMUb2IS8KSzXnYfR37v4ZO7FynBKFwIYv/J/gj/HLFEED62+b4wQioU4xsJ/Ud9oc/QYrg0dMtf4wFTu6XPWjsK58lJDRYzfzPxo2ntUWHQlsPtXX06vfckgl5b3oHxIw== luciano@archlinux"
    ];

    # Default - used for bootstrapping.
    password = "pw";
    shell = pkgs.zsh;
  };
  programs.zsh.enable = true;
  home-manager = {
    extraSpecialArgs = {
      inherit inputs;
    };
    users.luciano = {
      imports = [
        ../rodrigo/features/claude-code
      ];
      home = {
        packages = with pkgs; [
          (writeShellApplication {
            name = "claude-statusline";
            runtimeInputs = [
              git
              jq
            ];
            text = builtins.readFile ./claude-statusline.sh;
          })
          bintools
          dmidecode
          fastfetch
          fd
          gitRepo
          htop
          jq
          kas
          lm_sensors
          nerd-fonts.meslo-lg
          nmap
          oelint-adv
          openfortivpn
          ripgrep
          tmux
          tmuxp
          tree
          unzip
          wget
        ];
        file = {
          ".yocto/site.conf".source = ./yocto/site.conf;
          ".yocto/oe-nix-terminal" = {
            source = ../rodrigo/yocto/oe-nix-terminal;
            executable = true;
          };
        };

        # Shared by bash and zsh.
        shellAliases = {
          # Insecure SSH and SCP aliases. I use this to connect to temporary devices
          # such as embedded devices under test or development so we don't need to
          # delete the fingerprint every time we reinstall them.
          issh = "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null";
          iscp = "scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null";
          # Claude Code with my personal account, without the company proxy.
          claude-personal = "env -u ANTHROPIC_BASE_URL -u ANTHROPIC_AUTH_TOKEN CLAUDE_CONFIG_DIR=$HOME/.claude-personal claude";
        };

        stateVersion = "23.05";
      };
      programs = {
        # set the bash configurations
        bash = {
          enable = true;
          bashrcExtra = ''
            parse_git_branch() {
                git branch 2> /dev/null | sed -e '/^[^*]/d' -e 's/* \(.*\)/(\1)/'
            }
            export PS1="\[\033[01;32m\]\u@\[\033[00m\]\[\033[01;35m\]\h\[\033[00m\]:\[\033[01;34m\]\w\[\e[91m\]\$(parse_git_branch)\[\e[00m\]$ "
          '';
        };
        emacs = {
          enable = true;
        };
        zsh = {
          enable = true;
          autosuggestion.enable = true;
          syntaxHighlighting.enable = true;
          plugins = [
            {
              name = "powerlevel10k";
              src = pkgs.zsh-powerlevel10k;
              file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
            }
          ];
          initContent = ''
            [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
          '';
        };
        fzf = {
          enable = true;
          enableBashIntegration = true;

          tmux.enableShellIntegration = true;
        };
        delta = {
          enable = true;
          enableGitIntegration = true;
          options.syntax-theme = "base16-256";
        };
        git = {
          enable = true;

          settings = {
            user = {
              name = "Luciano Dittgen";
              email = "luciano.dittgen@ossystems.tech";
            };
            core = {
              sshCommand = "${pkgs.openssh}/bin/ssh -F ~/.ssh/config";
              editor = "emacs";
            };
            # Run gh by name: a store path here would outlive garbage
            # collection in the `repo` tool's cached git config.
            credential =
              let
                gh = {
                  helper = [
                    ""
                    "!gh auth git-credential"
                  ];
                };
              in
              {
                "https://github.com" = gh;
                "https://gist.github.com" = gh;
              };
          };
        };
        # Sessions without an SSH agent, such as T3 Code's, reach GitHub over
        # HTTPS with gh's login.
        gh = {
          enable = true;
          settings.git_protocol = "https";
          gitCredentialHelper.enable = false;
        };
        ssh = {
          enable = true;
          enableDefaultConfig = false;

          settings = {
            "*" = { };
            "*.ossystems.com.br" = {
              HostkeyAlgorithms = "+ssh-rsa";
              PubkeyAcceptedAlgorithms = "+ssh-rsa";
              UserKnownHostsFile = ossystemsKnownHosts;
            };
            # Git rewrites code.ossystems.com.br URLs to this host.
            "code.ossystems.io" = {
              UserKnownHostsFile = ossystemsKnownHosts;
            };
            "*.lab.ossystems" = {
              ForwardAgent = true;
              ForwardX11 = true;
              ForwardX11Trusted = true;
            };
          };
        };
      };
    };
  };
}
