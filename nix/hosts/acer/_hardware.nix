# Acer hardware not covered by the generated hardware-configuration.
{ lib, ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Keep the BIOS's harmless ACPI errors (undefined DSSP symbol on a SATA
  # port) off the boot screen. They are still in `journalctl -k`.
  boot.consoleLogLevel = 3;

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

  hardware.graphics.enable = true;

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    branch = "legacy_580";
    open = false;
    modesetting.enable = true;
  };

  fileSystems."/mnt/smallv" = {
    device = "/dev/disk/by-uuid/02510a50-01b0-462c-a1a3-736a40674b5e";
    fsType = "ext4";
    options = [ "nofail" ];
  };
}
