{ inputs, ... }:

{
  # Public web server: a Hetzner Cloud CX22 (x86_64, 2 vCPU, 4 GB) running
  # ELSEWHERE at https://smallv.fyi. Installed with nixos-anywhere:
  #
  #   nix run github:nix-community/nixos-anywhere -- --flake .#vps --target-host root@<address>
  #
  # Then rebuilt like the other machines. It is reached over SSH with keys
  # only; Tailscale is on too, for reaching it without the public address.
  flake.nixosConfigurations.vps = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };

    modules = with inputs.self.nixosModules; [
      base
      elsewhere
      postgresql
      inputs.disko.nixosModules.disko
      ./_disko.nix

      (
        {
          lib,
          modulesPath,
          ...
        }:
        {
          imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

          networking.hostName = "vps";

          boot.loader.grub = {
            enable = true;
            efiSupport = true;
            efiInstallAsRemovable = true;
          };
          boot.initrd.availableKernelModules = [
            "ahci"
            "xhci_pci"
            "virtio_pci"
            "virtio_scsi"
            "sd_mod"
            "sr_mod"
          ];

          my.sshFrom = [
            "lenovo"
            "acer"
          ];

          # Nobody types a password here: SSH is keys only, and the user has
          # none to type. Being in wheel is what grants root.
          security.sudo.wheelNeedsPassword = false;

          # Nothing to sync on a public server.
          services.syncthing.enable = lib.mkForce false;

          # Releases are built here (see the elsewhere module), with the same
          # Erlang and Elixir as the other machines.
          home-manager.users.smallv.imports = [ ../../../home/beam.nix ];

          my.elsewhere.host = "smallv.fyi";

          # Caddy gets a Let's Encrypt certificate for both names on first
          # request; www sends visitors to the bare domain.
          services.caddy = {
            enable = true;
            virtualHosts."smallv.fyi".extraConfig = ''
              encode zstd gzip
              reverse_proxy 127.0.0.1:4001
            '';
            virtualHosts."www.smallv.fyi".extraConfig = ''
              redir https://smallv.fyi{uri} permanent
            '';
          };

          networking.firewall.allowedTCPPorts = [
            80
            443
          ];

          system.stateVersion = "26.11";
        }
      )
    ];
  };
}
