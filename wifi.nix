# BCM4331 via Broadcom's `wl`: unmaintained, with known CVEs, so nixpkgs marks it insecure.
# The open `b43` needs extracted firmware and is slower on 802.11n.
# Shared with the installer ISO.
{ config, lib, ... }:
{
  boot.extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
  boot.kernelModules = [ "wl" ];
  boot.blacklistedKernelModules = [
    "b43"
    "bcma"
    "ssb"
    "brcmfmac"
    "brcmsmac"
  ];

  nixpkgs.config.allowUnfreePackages = [ "broadcom-sta" ];
  nixpkgs.config.allowInsecurePredicate = pkg: lib.getName pkg == "broadcom-sta";
}
