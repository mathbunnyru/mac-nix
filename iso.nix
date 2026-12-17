# Minimal installer ISO + Broadcom Wi-Fi driver, NetworkManager (`nmtui`), git and disko.
{
  lib,
  pkgs,
  disko,
  ...
}:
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
    disko.packages.${pkgs.stdenv.hostPlatform.system}.disko
  ];

  # Readable console on the Retina panel.
  console = {
    earlySetup = true;
    font = "ter-v32n";
    packages = [ pkgs.terminus_font ];
  };
}
