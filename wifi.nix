# Broadcom BCM4331 Wi-Fi, driven by Broadcom's proprietary `wl` (broadcom-sta): unmaintained,
# with known CVEs, so nixpkgs marks it insecure. The open `b43` also supports this chip,
# but needs separately extracted firmware and is slower on 802.11n.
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
