{ inputs, ... }:
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
  ];

  home-manager = {
    # Homes use the system's nixpkgs and its config.
    useGlobalPkgs = true;
    useUserPackages = true;
  };
}
