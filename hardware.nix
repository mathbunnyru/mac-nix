# MacBook Pro Retina 15" Late 2013 (MacBookPro11,2 / MacBookPro11,3).
# Generic Apple/Haswell bits (mbpfan, microcode, VA-API, fstrim) come from nixos-hardware.
{ config, lib, ... }:
{
  imports = [ ./wifi.nix ];

  options.macbook.nvidiaOff = lib.mkEnableOption ''
    powering off the NVIDIA GT 750M (MacBookPro11,3 only).
    Requires the firmware to boot on the Intel GPU, see README'';

  config = lib.mkMerge [
    {
      boot.initrd.availableKernelModules = [
        "xhci_pci"
        "ahci"
        "usbhid"
        "usb_storage"
        "sd_mod"
      ];
      boot.kernelModules = [ "kvm-intel" ];

      hardware.facetimehd.enable = true; # FaceTime HD camera
      services.thermald.enable = true;

      # The USB controller (XHC1) wakes the Mac right after suspend.
      services.udev.extraRules = ''
        SUBSYSTEM=="pci", KERNEL=="0000:00:14.0", ATTR{power/wakeup}="disabled"
      '';

      nixpkgs.config.allowUnfreePredicate =
        pkg:
        builtins.elem (lib.getName pkg) [
          "broadcom-sta"
          "facetimehd-firmware"
        ];
    }

    (lib.mkIf config.macbook.nvidiaOff {
      # Once the Intel GPU drives the panel, switch the idle NVIDIA GPU off via gmux.
      systemd.services.nvidia-off = {
        description = "Power off the discrete NVIDIA GPU";
        wantedBy = [ "display-manager.service" ];
        before = [ "display-manager.service" ];
        after = [ "sys-kernel-debug.mount" ];
        serviceConfig.Type = "oneshot";
        script = ''
          f=/sys/kernel/debug/vgaswitcheroo/switch
          for _ in $(seq 20); do grep -q DIS "$f" 2>/dev/null && break; sleep 0.5; done
          if grep -q 'IGD:+' "$f"; then echo OFF > "$f"; fi
        '';
      };
    })
  ];
}
