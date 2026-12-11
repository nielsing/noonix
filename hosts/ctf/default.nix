{
  imports = [
    ../../nixos/configuration.nix
    ./hardware-configuration.nix
  ];

  networking.hostName = "ctfnix";

  boot.initrd.luks.devices."luks-af2b6f74-5926-4b06-a981-a8305cab2f41".device = "/dev/disk/by-uuid/af2b6f74-5926-4b06-a981-a8305cab2f41";

  services.upower.enable = true;

  system.stateVersion = "24.05";
}
