{
  description = "My Raspberry Pis' NixOS flakes";

  nixConfig = {
    extra-substituters = [
      "https://nixos-raspberrypi.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixos-raspberrypi.url = "github:nvmd/nixos-raspberrypi/main";

    copyparty.url = "github:9001/copyparty";
  };

  outputs =
    {
      nixpkgs,
      nixos-raspberrypi,
      copyparty,
      ...
    }@inputs:
    {
      nixosConfigurations.rpi4 = nixos-raspberrypi.lib.nixosSystem {
        nixpkgs = nixpkgs; # use NixOS's nixpkgs instead of nixos-raspberrypi's
        specialArgs = {
          inherit inputs;
          pubkeys = (import ./constants/pubkeys.nix).pleiades;
        };
        modules = [
          copyparty.nixosModules.default
          ./modules/rpi4
          ./pleiades/alcyone
          { system.stateVersion = "26.11"; }
        ];
      };
    };
}
