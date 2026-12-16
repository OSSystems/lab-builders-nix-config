{ inputs, ... }:
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
  ];

  home-manager = {
    # Homes use the system's nixpkgs, with its overlays and config.
    useGlobalPkgs = true;
    useUserPackages = true;
  };
}
