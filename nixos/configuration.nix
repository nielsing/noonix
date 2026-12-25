{
  inputs,
  pkgs,
  ...
}: let
  appPkgs = import inputs.nixpkgs-apps {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
in {
  imports = [
    ./audio.nix
    ./bluetooth.nix
    ./docker.nix
    ./firmware.nix
    ./fonts.nix
    ./greeter.nix
    ./hyprland.nix
    ./networking.nix
    ./nix.nix
    ./timezone.nix
    ./users.nix
  ];

  # Bootloader
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # Configure keymap in X11, I don't think this is needed
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Add documentation
  documentation = {
    enable = true;
    man.enable = true;
    doc.enable = false;
    dev.enable = true;
    info.enable = true;
    nixos.enable = true;
  };

  environment.systemPackages = with pkgs; [
    # GUIs
    appPkgs.burpsuite
    android-studio
    android-tools
    bemoji # Emoji selector using wofi
    appPkgs.chromium
    appPkgs.discord
    appPkgs.firefox
    ghidra
    kitty
    pavucontrol
    appPkgs.slack
    spotify
    thunar

    # General basics
    brightnessctl
    libnotify
    man-pages
    man-pages-posix
    networkmanagerapplet
    pamixer
    pinentry-qt
    poppler-utils

    # (Hypr|Way)land basics
    wl-clipboard
    wofi
    wtype

    # Screenshots & recording in Hyprland
    grim
    hyprpicker
    hyprshot
    slurp

    # CLI Tools
    dig
    evans
    imv
    file
    gnupg
    htop
    hyperfine
    jadx
    jq
    libqalculate
    moreutils
    mprocs
    neovim
    openssl
    ripgrep
    ripgrep-all
    sdcv
    sshuttle
    temporal
    temporal-cli
    tldr
    units
    unixtools.xxd
    unixtools.netstat
    unzip
    w3m
    watchexec
    wget
    whois
    wireguard-tools
    yq
    zip
    zizmor

    # Development tools
    alejandra
    ansible
    basedpyright
    (pkgs.ccls.override { llvmPackages = pkgs.llvmPackages_21; })
    gcc
    go
    gopls
    just
    kubectl
    lua
    lua-language-server
    nixd
    protobuf
    protoc-gen-go
    protoc-gen-go-grpc
    python3
    rustup
    stylua
    terraform
    terraform-ls
    tinymist
    typst
    typstyle
    uv
  ];
}
