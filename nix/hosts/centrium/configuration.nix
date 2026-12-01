{ inputs, ... }:

{
  imports =
    with inputs.nixos-hardware.nixosModules;
    [
      common-cpu-intel
      common-pc-ssd
    ]
    ++ [
      ../features/required
      ../features/shared-state-yocto
      ../features/zram-swap.nix
      ./partitioning.nix
      ./t3code.nix
    ];

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "usbhid"
      ];
    };
    kernelModules = [ "kvm-intel" ];
  };
}
