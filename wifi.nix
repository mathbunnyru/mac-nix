# Broadcom BCM4360 Wi-Fi. The only driver for it is Broadcom's proprietary `wl`
# (broadcom-sta): unmaintained, with known CVEs, so nixpkgs marks it insecure.
# Shared by the installed system and the installer ISO.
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

  nixpkgs.config.allowInsecurePredicate = pkg: lib.getName pkg == "broadcom-sta";
}
