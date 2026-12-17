# Minimal installer ISO + Broadcom Wi-Fi driver, NetworkManager (`nmtui`), git, disko
# and `install-macbook`, which does the whole install.
{
  lib,
  pkgs,
  disko,
  ...
}:
let
  diskoCli = disko.packages.${pkgs.stdenv.hostPlatform.system}.disko;

  install-macbook = pkgs.writeShellApplication {
    name = "install-macbook";
    runtimeInputs = [
      pkgs.git
      pkgs.util-linux
      diskoCli
    ];
    text = builtins.readFile ./install-macbook.bash;
  };
in
{
  imports = [ ./wifi.nix ];

  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "broadcom-sta";

  # Also turns on wpa_supplicant (D-Bus controlled), which NetworkManager drives.
  networking.networkmanager.enable = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  environment.systemPackages = [
    pkgs.git
    diskoCli
    install-macbook
  ];

  # Shown on the console at boot, below the installer's own help.
  services.getty.helpLine = ''
    To install NixOS on this MacBook, run `install-macbook`.
  '';

  # Readable console on the Retina panel.
  console = {
    earlySetup = true;
    font = "ter-v32n";
    packages = [ pkgs.terminus_font ];
  };
}
