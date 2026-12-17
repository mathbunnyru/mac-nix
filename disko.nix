# Whole-disk layout: 1G EFI partition + LUKS-encrypted ext4 root.
# Used by `disko` during installation and for fileSystems/LUKS config afterwards.
{
  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/sda"; # internal SSD (PCIe AHCI) — verify with `lsblk` before installing
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          size = "100%";
          content = {
            type = "luks";
            name = "cryptroot";
            settings.allowDiscards = true;
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
            };
          };
        };
      };
    };
  };
}
