# Environment

You run on a NixOS host in the O.S. Systems lab.

- There are no FHS paths such as `/usr/bin` or `/lib`. A tool exists only
  when the system or the user's Home Manager configuration declares it.
- For a missing tool, run it with `nix shell nixpkgs#<pkg> -c <cmd>`, or
  add it to the project's flake. Do not install it with `nix profile`,
  `pip install --user`, `npm -g` or similar.
- Prebuilt binaries for generic Linux do not run here. Use the Nix package.
- GitHub CLI (`gh`): `gh issue|pr create|edit|comment --attach <file>`
  uploads images and videos; see `--help` for syntax. If an upload fails
  on `create` or `edit`, the issue or PR is still written and `gh` exits
  non-zero. Check its state before you retry.
- Other users share this host. Keep work inside your home and the
  project. Do not change system files or other users' files.
- All lab hosts share the Yocto download cache and sstate cache:
  `/srv/yocto/{download-cache,sstate-cache}` over NFS, and
  `/srv/nfs/yocto/...` on hyper, which serves them. Do not delete or
  clean their contents.
