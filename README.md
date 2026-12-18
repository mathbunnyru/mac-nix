# mac-nix

NixOS 26.11 (KDE Plasma) for a **MacBook Pro Retina 15" Late 2013** (`MacBookPro11,2` / `MacBookPro11,3`).
Wipes macOS and installs onto a LUKS-encrypted SSD.

| File                     | What                                                                                                        |
| ------------------------ | ----------------------------------------------------------------------------------------------------------- |
| `flake.nix`              | Inputs, the `macbook` system, the installer ISO                                                             |
| `configuration.nix`      | System: boot, network, locale (metric units), users, Nix                                                    |
| `desktop.nix`            | KDE Plasma (auto-login), touchpad, favourite apps, battery percentage, PipeWire, Bluetooth, printing, fonts |
| `plasma-pins.js`         | Plasma script that pins the favourite apps to the panel                                                     |
| `plasma-battery.js`      | Plasma script that shows the battery percentage                                                             |
| `apps.nix`               | Firefox, Thunderbird, 1Password, rootless Docker, telemetry opt-outs                                        |
| `home.nix`               | User: fish, starship, git, gh, GnuPG, neovim, Zed, Claude Code, C++ toolchain, CLI tools, apps              |
| `hardware.nix`           | Mac specifics: FaceTime HD camera, thermald, suspend fix, optional NVIDIA-off                               |
| `keyboard.nix`           | Mac-style shortcuts (⌘C/⌘V…, ⌘Tab, ⌥←/→) via kanata, English + Russian layouts                              |
| `kwin-terminal-focus.js` | KWin script that reports whether a terminal has focus                                                       |
| `terminal-focus.py`      | Passes that on to kanata, so ⌘ sends the terminal's shortcuts there                                         |
| `wifi.nix`               | Broadcom BCM4360 Wi-Fi driver (`wl`)                                                                        |
| `disko.nix`              | Disk layout: 1G EFI + LUKS ext4                                                                             |
| `iso.nix`                | Installer ISO with the Wi-Fi driver and `install-macbook`                                                   |
| `install-macbook.bash`   | The installer's `install-macbook`: Wi-Fi, disk, install, login password                                     |

## 1. Build the installer

The stock NixOS ISO has no driver for this Mac's Wi-Fi, so CI builds one that does and publishes it as a new release (~10 min), keeping the newest 3.
It rebuilds automatically when a push to `main` changes the ISO's inputs; to rebuild by hand: **Actions → Installer ISO → Run workflow**.

## 2. Write the USB stick (on another Mac)

```sh
gh release download -R mathbunnyru/mac-nix --pattern '*.iso' --clobber
diskutil list external                      # find the stick, e.g. /dev/disk4 — double-check!
diskutil unmountDisk /dev/disk4
sudo dd if=nixos-macbook-installer.iso of=/dev/rdisk4 bs=4m status=progress
diskutil eject /dev/disk4                   # "disk not readable" popup → Ignore
```

## 3. MacBookPro11,3 only: prefer the Intel GPU (optional)

The 11,3 also has an NVIDIA GT 750M. It works as-is (nouveau), but runs hotter.
To boot on the Intel GPU instead, **before wiping** start the old Mac in Recovery (hold ⌘R at power-on),
open Utilities → Terminal and run:

```sh
nvram fa4ce28d-b62f-4c99-9cc3-6815686e30f9:gpu-power-prefs=%01%00%00%00
```

Then set `macbook.nvidiaOff = true;` in `configuration.nix` to power the NVIDIA GPU off.

## 4. Install

Back up first: this erases the whole SSD.
Plug in the stick, power on holding **⌥ Option**, pick **EFI Boot**, then run:

```sh
install-macbook
```

It walks through the install:

1. If there's no network yet, opens `nmtui` to connect to Wi-Fi.
2. Clones this repo to `/tmp/mac-nix`.
3. Shows the disk from `disko.nix` (the internal SSD, `/dev/sda`) and refuses to go on if it's a USB disk.
   `disko` then asks you to type `yes` before erasing it, and for the disk encryption passphrase.
4. Installs the `macbook` system, asks for your login password and powers off.
   Remove the stick, then power on.

If the disk is wrong, set it in `/tmp/mac-nix/disko.nix` and run `install-macbook` again.

No Wi-Fi? A Thunderbolt Ethernet adapter or Android USB tethering works too.

## 5. Use

```sh
git clone https://github.com/mathbunnyru/mac-nix ~/mac-nix
rebuild     # fish abbr: sudo nixos-rebuild switch --flake ~/mac-nix
update      # fish abbr: nix flake update + rebuild
```

## Keyboard

`keyboard.nix` remaps keys with [kanata](https://github.com/jtroo/kanata) so Mac shortcuts work:

- ⌘ acts as Ctrl: ⌘C/⌘V/⌘X, ⌘Z/⌘⇧Z, ⌘T/⌘W/⌘Q, ⌘F, ⌘L… The physical Ctrl key stays Ctrl.
- ⌘Tab and ⌘⇧Tab switch windows, ⌘\` cycles an app's windows, ⌘Space opens KRunner, ⌘H and ⌘M minimise.
- ⌘←/→ jump to the start/end of the line, ⌘↑/↓ of the document. ⌥←/→ and ⌥⌫ move and delete by word.
- ⌘1…⌘9 and ⌘⇧[ / ⌘⇧] switch tabs, ⌃⌘F toggles full screen, ⌃⌘Q locks the screen.
- ⌘⇧3 screenshots the whole screen, ⌘⇧4 and ⌘⇧5 open Spectacle to pick a region.
- F4 (Launchpad) opens the Application Launcher.
- Ctrl+Space switches between the English and Russian layouts.

In Konsole ⌘ sends its Ctrl+Shift shortcuts: ⌘C/⌘V copy and paste, ⌘T/⌘N open a tab / window, ⌘W/⌘Q close them,
⌘F finds, ⌘K clears. Ctrl + key goes to the shell, so Ctrl+C still interrupts.
If the keyboard ever stops responding, hold left Ctrl+Space+Escape together to stop kanata.

## No telemetry

- Firefox and Thunderbird: enterprise policies turn off telemetry, studies, Pocket and sponsored content. Firefox also gets uBlock Origin.
- Zed: metrics and crash diagnostics off.
- KDE Plasma: automatic crash reports and usage stats are opt-in and stay off. Location services (geoclue) are off.
- `DO_NOT_TRACK=1`, `GH_TELEMETRY=false` and opt-outs for Claude Code, .NET, Next.js, Hugging Face and HashiCorp.
- NixOS itself collects nothing.

## Caveats

- The Broadcom `wl` driver is proprietary and unmaintained, with known CVEs. nixpkgs marks it insecure, and `wifi.nix` allows it explicitly. A USB Wi-Fi dongle with an in-kernel driver is the safer choice.
- CI only proves the config builds, not that it works on the hardware. `macbook.nvidiaOff` in particular is untested.
- Zed should render via OpenGL on the Iris Pro, whose Vulkan support is incomplete. If it feels sluggish, look for `Using GPU` in `~/.local/share/zed/logs/Zed.log`; `llvmpipe` there means software rendering.

## Development

- `ci.yml` builds the full system on every push, and `pre-commit.yml` runs the hooks. `iso.yml` rebuilds and publishes the installer when `flake.nix`, `flake.lock`, `iso.nix`, `wifi.nix` or `install-macbook.bash` change on `main`; PRs only build it.
- Hooks (`.pre-commit-config.yaml`): Nix formatting and lints (nixfmt, deadnix, statix), shfmt, prettier and cspell.
- Actions and hooks are pinned to commit hashes. Dependabot bumps each set weekly in one grouped PR.

```sh
prek install              # or: pre-commit install
prek run --all-files
```
