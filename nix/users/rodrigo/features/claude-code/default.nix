{ inputs, pkgs, ... }:
let
  inherit (inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}) claude-code;

  claudeWrapped = pkgs.writeShellScriptBin "claude" ''
    # Workaround for https://github.com/anthropics/claude-code/issues/25418
    # Agent teams install an unpatched Linux binary to ~/.local/share/claude
    # that is incompatible with NixOS. Clean up the installation directory
    # so it doesn't get used as an update source.
    rm -rf "$HOME/.local/share/claude"

    exec ${claude-code}/bin/claude --dangerously-skip-permissions "$@"
  '';
in
{
  home = {
    packages = with pkgs; [ jq ];
    # Place the wrapper at ~/.local/bin/claude so it takes precedence over
    # the Nix profile entry, preventing agent-teams-installed binaries from
    # shadowing the Nix-managed wrapper.
    file.".local/bin/claude".source = "${claudeWrapped}/bin/claude";
  };
  programs.claude-code = {
    enable = true;
    package = claudeWrapped;
  };
}
