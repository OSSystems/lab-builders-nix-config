# T3 Code for luciano. T3 Code desktop reaches centrium as an SSH environment:
# over SSH, it starts the `t3` server on ~/.t3 and tunnels to it. No service
# runs on its own.
{ inputs, pkgs, ... }:

{
  environment.systemPackages = [
    inputs.t3code-nix.packages.${pkgs.stdenv.hostPlatform.system}.t3code-server
  ];

  # T3 Code starts each agent in a scope of the user's systemd manager. With
  # linger, that manager keeps running after the SSH session that started the
  # server closes.
  users.users.luciano.linger = true;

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
