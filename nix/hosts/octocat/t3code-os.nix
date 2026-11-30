# A T3 Code server for otavio. T3 Code desktop reaches it as an SSH
# environment: over SSH, it finds the server that runs on ~/.t3 and tunnels to
# its loopback port. Thus nginx serves no one: the firewall keeps port 80 closed
# and the virtual host has no TLS.
{
  inputs,
  config,
  pkgs,
  ...
}:

let
  inherit (pkgs.stdenv.hostPlatform) system;
in
{
  imports = [ inputs.t3code-nix.nixosModules.t3code-os ];

  services.t3code-os = {
    enable = true;
    package = inputs.t3code-nix.packages.${system}.t3code-server;
    inherit (config.networking) domain;
    publicScheme = "http";
    virtualHost = { };
    extraPackages = [ pkgs.direnv ];
    users.otavio = {
      port = 40001;
      # The agents and tools of otavio's Home Manager profile.
      extraPackages = [ config.home-manager.users.otavio.home.path ];
    };
  };

  # T3 Code's integrated browser draws text with the host's fonts. Without
  # fontconfig, Chromium finds no font to fall back to, fails to load the
  # pages' web fonts too, and shows no text at all.
  fonts = {
    fontconfig.enable = true;
    packages = with pkgs; [
      dejavu_fonts
      liberation_ttf
      noto-fonts
    ];
  };
}
