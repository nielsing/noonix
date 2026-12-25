{
  imports = [
    ../../nixos/configuration.nix
    ../../nixos/power.nix
    ../../nixos/restic.nix
    ./hardware-configuration.nix
  ];

  networking.hostName = "loonix";

  # Encrypted swap used for hibernation.
  boot.initrd.luks.devices."luks-b09fb35e-5c8a-423b-a855-76f0898d1190".device = "/dev/disk/by-uuid/b09fb35e-5c8a-423b-a855-76f0898d1190";

  services.tailscale.enable = false;

  system.stateVersion = "24.11";
}
