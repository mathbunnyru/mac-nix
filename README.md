# mac-nix

NixOS 26.11 (KDE Plasma) for a **MacBook Pro Retina 15" Early 2013** (`MacBookPro10,1`).
Wipes macOS and installs onto a LUKS-encrypted SSD.

| File                         | What                                                                                                        |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------- |
| `flake.nix`                  | Inputs, the `macbook` system, the installer ISO                                                             |
| `configuration.nix`          | System: boot, network, locale (metric units), users, Nix                                                    |
| `desktop/default.nix`        | KDE Plasma (auto-login), touchpad, favourite apps, battery percentage, PipeWire, Bluetooth, printing, fonts |
| `desktop/plasma-pins.js`     | Plasma script that pins the favourite apps to the panel                                                     |
| `desktop/plasma-battery.js`  | Plasma script that shows the battery percentage                                                             |
| `apps.nix`                   | Firefox, Thunderbird, 1Password, rootless Docker, telemetry opt-outs                                        |
| `home.nix`                   | User: fish, starship, git, gh, GnuPG, neovim, Zed, Claude Code, C++ toolchain, CLI tools, apps              |
| `hardware.nix`               | Mac specifics: Intel VA-API, thermald, suspend fix, optional NVIDIA-off                                     |
| `keyboard/default.nix`       | Mac-style shortcuts (⌘C/⌘V…, ⌘Tab, ⌥←/→) via kanata, English + Russian layouts                              |
| `keyboard/kwin-app-focus.js` | KWin script that reports whether a terminal or Dolphin has focus                                            |
| `keyboard/app-focus.py`      | Passes that on to kanata, so ⌘ sends that app's shortcuts there                                             |
| `wifi.nix`                   | Broadcom BCM4331 Wi-Fi driver (`wl`)                                                                        |
| `disko.nix`                  | Disk layout: 1G EFI + LUKS ext4                                                                             |
| `iso.nix`                    | Installer ISO with the Wi-Fi driver and `install-macbook`                                                   |
| `install-macbook.bash`       | The installer's `install-macbook`: Wi-Fi, disk, install, login password                                     |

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

## 3. Boot on the Intel GPU

Besides the Intel HD 4000, the Mac has an NVIDIA GT 650M, which runs hotter.
`configuration.nix` powers it off (`macbook.nvidiaOff = true;`), which needs the Mac to boot on the Intel GPU.
To set that, **before wiping** start the old Mac in Recovery (hold ⌘R at power-on),
open Utilities → Terminal and run:

```sh
nvram fa4ce28d-b62f-4c99-9cc3-6815686e30f9:gpu-power-prefs=%01%00%00%00
```

Or, on an already installed system, set the same variable from NixOS:

```sh
printf '\x07\x00\x00\x00\x01\x00\x00\x00' | sudo tee /sys/firmware/efi/efivars/gpu-power-prefs-fa4ce28d-b62f-4c99-9cc3-6815686e30f9 >/dev/null
```

External displays (HDMI, Thunderbolt) are wired to the NVIDIA GPU, so they won't work with it off.
To use the NVIDIA GPU instead (nouveau), set `nvidiaOff` to `false` and reset NVRAM (hold ⌥⌘PR at power-on).
Do one or the other: with `nvidiaOff` on but the Mac booted on NVIDIA, the GPU stays on and 1Password's window is blank.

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
update      # fish abbr: git pull + rebuild
```

## Keyboard

`keyboard/default.nix` remaps keys with [kanata](https://github.com/jtroo/kanata) so Mac shortcuts work:

- ⌘ acts as Ctrl: ⌘C/⌘V/⌘X, ⌘Z/⌘⇧Z, ⌘T/⌘W/⌘Q, ⌘F, ⌘L… The physical Ctrl key stays Ctrl.
- ⌘Tab and ⌘⇧Tab switch windows, ⌘\` cycles an app's windows, ⌘Space opens KRunner, ⌘H and ⌘M minimise.
- ⌘←/→ jump to the start/end of the line, ⌘↑/↓ of the document. ⌥←/→ and ⌥⌫ move and delete by word.
- ⌘1…⌘9 and ⌘⇧[ / ⌘⇧] switch tabs, ⌃⌘F toggles full screen, ⌃⌘Q locks the screen.
- ⌘⇧3 screenshots the whole screen, ⌘⇧4 and ⌘⇧5 open Spectacle to pick a region.
- F4 (Launchpad) opens the Application Launcher.
- Ctrl+Space switches between the English and Russian layouts.

In Konsole ⌘ sends its Ctrl+Shift shortcuts: ⌘C/⌘V copy and paste, ⌘T/⌘N open a tab / window, ⌘W/⌘Q close them,
⌘F finds, ⌘K clears, ⌘Z and ⌘D do nothing. Ctrl + key goes to the shell, so Ctrl+C still interrupts.
If the keyboard ever stops responding, hold left Ctrl+Space+Escape together to stop kanata.

In Dolphin ⌘ sends Finder's shortcuts: ⌘↑ goes to the parent folder, ⌘↓ opens,
⌘⌫ moves to the Trash and ⌘⇧⌫ empties it (after asking), ⌘[ / ⌘] go back / forward,
⌘I shows properties, ⌘⇧. toggles hidden files, ⌘⇧G goes to a folder, ⌘⇧H home,
⌘1/2/3 switch between the icons, compact and details views, and ⌘, opens the settings.
⌘⇧N (new folder) and ⌘D (duplicate) are Dolphin's own and already match.

## No telemetry

- Firefox and Thunderbird: enterprise policies turn off telemetry, studies, recommended stories and sponsored content. Firefox also gets uBlock Origin.
- Zed: metrics and crash diagnostics off.
- KDE Plasma: automatic crash reports and usage stats are opt-in and stay off. Location services (geoclue) are off.
- `DO_NOT_TRACK=1`, `GH_TELEMETRY=false` and opt-outs for Claude Code, .NET, Next.js, Hugging Face and HashiCorp.
- NixOS itself collects nothing.

## Caveats

- The Broadcom `wl` driver is proprietary and unmaintained, with known CVEs. nixpkgs marks it insecure, and `wifi.nix` allows it explicitly. A USB Wi-Fi dongle with an in-kernel driver is the safer choice.
- CI only proves the config builds, not that it works on the hardware.
- After setting `gpu-power-prefs`, the variable no longer shows in `/sys/firmware/efi/efivars`, but the firmware keeps it: the Mac still boots on the Intel GPU.
- Zed's terminal panel doesn't count as a terminal: ⌘C there sends Ctrl+C, which interrupts. Copy and paste with Ctrl+Shift+C/V.
- Zed should render via OpenGL on the HD 4000, whose Vulkan support is incomplete. If it feels sluggish, look for `Using GPU` in `~/.local/share/zed/logs/Zed.log`; `llvmpipe` there means software rendering.

## Development

- `ci.yml` builds the full system and `pre-commit.yml` runs the hooks, on pushes to `main` and on PRs. `iso.yml` rebuilds and publishes the installer when `flake.nix`, `flake.lock`, `iso.nix`, `wifi.nix` or `install-macbook.bash` change on `main`; PRs only build it.
- Hooks (`.pre-commit-config.yaml`): Nix formatting and lints (nixfmt, deadnix, statix), shfmt, prettier and cspell.
- Actions and hooks are pinned to commit hashes. Dependabot bumps each set weekly in one grouped PR.
- `update-flake-lock.yml` runs `nix flake update` every Monday and opens (or refreshes) a PR, then starts CI, the hooks and the ISO build on it, since PRs opened by Actions don't trigger them. Merge it, then run `update` on the Mac.

```sh
prek install              # or: pre-commit install
prek run --all-files
```
