{ inputs, ... }:

{
  flake.nixosConfigurations.lenovo = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };

    modules = [
      inputs.self.nixosModules.desktop
      inputs.self.nixosModules.broadcomWifi
      ./_hardware-configuration.nix
      ./_hardware.nix

      {
        networking.hostName = "lenovo";
        my.rustdeskDrm = true;

        my.sshFrom = [
          "acer"
          "beelink"
        ];

        # Set this to the release used for the initial Lenovo installation.
        system.stateVersion = "26.05";
      }
    ];
  };
}
