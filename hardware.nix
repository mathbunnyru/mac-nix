# MacBookPro10,1: Ivy Bridge, HD 4000 + NVIDIA GT 650M.
{ config, lib, ... }:
{
  imports = [ ./wifi.nix ];

  options.macbook.nvidiaOff = lib.mkEnableOption ''
    powering off the NVIDIA GT 650M.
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

      hardware.enableRedistributableFirmware = true;
      hardware.intelgpu.vaapiDriver = "intel-vaapi-driver"; # the only VA-API driver for Ivy Bridge
      services.thermald.enable = true;
      # NixOS defaults to aggressive (fan maxed above 78 °C), which any burst hits on this CPU.
      # mbpfan's own thresholds (63/66/86 °C) are still far below the 105 °C throttle point.
      services.mbpfan.aggressive = false;

      # The USB controller (XHC1) wakes the Mac right after suspend.
      services.udev.extraRules = ''
        SUBSYSTEM=="pci", KERNEL=="0000:00:14.0", ATTR{power/wakeup}="disabled"
      '';

      nixpkgs.config.allowUnfreePackages = [ "broadcom-sta" ];
    }

    (lib.mkIf config.macbook.nvidiaOff {
      # Only once the Intel GPU drives the panel.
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
