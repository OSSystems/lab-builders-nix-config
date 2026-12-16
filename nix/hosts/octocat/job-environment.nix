# What CI jobs find in octocat's microVM runners.
{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.octocat = {
    jobPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      readOnly = true;
    };
    runnerPackage = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
    };
  };

  config = {
    octocat = {
      jobPackages = with pkgs; [
        bats
        cachix
        config.nix.package
        config.virtualisation.docker.package
        coreutils
        curl
        diffutils
        file
        gawk
        gcc
        # envsubst, which sigstore/cosign-installer calls.
        gettext
        gh
        glibc.bin
        gnumake
        gnupatch
        gnupg
        inetutils
        jq
        nix-eval-jobs
        nodejs_24
        openssh
        openssl
        procps
        python3
        rsync
        shellcheck
        unzip
        util-linux
        which
        xz
        zip
      ];
      # Node 24 only: hashFiles() runs on node24, and the runners force
      # node20 actions onto node24.
      runnerPackage = pkgs.github-runner;
    };

    programs.nix-ld = {
      enable = true;
      # Playwright's downloaded Chromium.
      libraries = with pkgs; [
        alsa-lib
        at-spi2-atk
        at-spi2-core
        atk
        cairo
        cups
        dbus
        expat
        glib
        gtk3
        libdrm
        libgbm
        libx11
        libxcb
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxkbcommon
        libxrandr
        mesa
        nspr
        nss
        pango
      ];
    };
  };
}
