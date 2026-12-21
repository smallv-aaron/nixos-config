# Beelink hardware not covered by the generated hardware-configuration.
{ lib, pkgs, ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Only root may read /boot: it holds the boot loader's random seed. Replaces
  # the generated 0022 masks.
  fileSystems."/boot".options = lib.mkForce [
    "fmask=0077"
    "dmask=0077"
  ];

  swapDevices = [
    {
      device = "/swapfile";
      size = 16 * 1024;
    }
  ];

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };

  fileSystems."/mnt/Backup" = {
    device = "/dev/disk/by-uuid/8408e456-a2ef-4d59-9164-64e22e146cbf";
    fsType = "ext4";
    options = [
      "nofail"
      "x-systemd.automount"
      "x-systemd.device-timeout=60s"
    ];
  };

  fileSystems."/mnt/Media" = {
    device = "/dev/disk/by-uuid/88aee508-87e1-4985-a2f6-a02d5cd46f0b";
    fsType = "ext4";
    options = [ "nofail" ];
  };
}
