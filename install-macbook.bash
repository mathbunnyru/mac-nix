# Installs NixOS on the MacBook from the installer ISO: Wi-Fi, disk, system, login password.
# iso.nix packages it as `install-macbook`, adding the shebang and `set -euo pipefail`.

repo=https://github.com/mathbunnyru/mac-nix
dir=/tmp/mac-nix

if [ "$(id -u)" -ne 0 ]; then
    exec sudo "$0" "$@"
fi

until timeout 20 git ls-remote "$repo" HEAD >/dev/null 2>&1; do
    echo "Can't reach GitHub. Connect to Wi-Fi in nmtui, then quit it (Ctrl-C here to stop)."
    read -rp "Press Enter to open nmtui. "
    nmtui connect
    nm-online -q -t 30 || true
done

# An earlier run's checkout is updated rather than replaced, so a local fix to disko.nix survives.
if [ -d "$dir" ]; then
    git -C "$dir" pull --ff-only
else
    git clone "$repo" "$dir"
fi

# From the config being installed, not the ISO, which may be older. Also fails before anything is
# erased if the config doesn't evaluate.
users=$(nix eval --raw "$dir#nixosConfigurations.macbook.config.users.users" --apply \
    'us: toString (builtins.filter (n: (builtins.getAttr n us).isNormalUser) (builtins.attrNames us))')

disk=$(nix eval --raw --file "$dir/disko.nix" disko.devices.disk.main.device)
if [ ! -b "$disk" ]; then
    echo "$disk from disko.nix doesn't exist. Find the internal SSD with lsblk," >&2
    echo "set it in $dir/disko.nix, and run install-macbook again." >&2
    exit 1
fi
echo
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,MOUNTPOINT "$disk"
echo
if [ "$(lsblk -dno TRAN "$disk")" = usb ]; then
    echo "$disk is a USB disk, probably this installer stick, not the internal SSD." >&2
    echo "Set the right disk in $dir/disko.nix and run install-macbook again." >&2
    exit 1
fi

echo "Next, disko asks you to type yes to erase $disk, then for the disk encryption passphrase."
disko --mode destroy,format,mount "$dir/disko.nix"

nixos-install --flake "$dir#macbook" --no-root-passwd

set_password() {
    echo "Set the login password for $1."
    for _ in 1 2 3; do
        nixos-enter --root /mnt -c "passwd $1" && return
    done
    echo "Couldn't set it. Before rebooting, run: nixos-enter --root /mnt -c 'passwd $1'" >&2
    return 1
}
for user in $users; do
    set_password "$user"
done

# The live system runs from the stick, so it has to stay in until the Mac is off.
read -rp "Installed. Press Enter to power off, then remove the USB stick (Ctrl-C to stay). "
poweroff
