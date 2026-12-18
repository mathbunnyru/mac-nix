# Desktop: KDE Plasma 6 on Wayland (KWin picks a HiDPI scale for the Retina panel),
# favourite apps, sound, Bluetooth, printing and fonts.
{
  lib,
  pkgs,
  user,
  ...
}:
let
  # Pinned to the panel and added to the Application Launcher's favourites (desktop file names).
  favoriteApps = [
    "com.onepassword.OnePassword.desktop"
    "org.kde.konsole.desktop"
    "org.kde.plasma-systemmonitor.desktop"
    "dev.zed.Zed.desktop"
  ];
  pins = map (app: "applications:${app}") favoriteApps;
  pinsHash = builtins.substring 0 8 (builtins.hashString "sha256" (toString pins));

  # Plasma runs each update script once per user, at login, and remembers it by its path.
  updateScript =
    name: text:
    pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/mac-nix-${name}.js" text;
in
{
  services.displayManager.sddm.enable = true; # the Plasma module runs it on Wayland, under KWin
  # The LUKS passphrase already guards boot, so skip the second login. The lock screen still asks.
  # Side effect: KWallet isn't unlocked at login and may prompt when an app needs it.
  services.displayManager.autoLogin = {
    enable = true;
    user = user.name;
  };
  services.desktopManager.plasma6.enable = true;
  programs.kde-pim.enable = false; # KMail, Kontact, Akonadi: Thunderbird instead
  services.geoclue2.enable = false; # location services off (Plasma turns them on)

  # Defaults for every touchpad. System Settings saves changes per device, which still win.
  environment.etc."xdg/kcminputrc".text = ''
    [Libinput][Defaults][Touchpad]
    TapToClick=true
    NaturalScroll=true
  '';

  # Favourite apps. Plasma keeps both lists in the user's profile, so these only seed them.
  # The Application Launcher reads this once, when it has no favourites yet (a new profile).
  environment.etc."xdg/kicker-extra-favoritesrc".text = ''
    [General]
    Append=${lib.concatStringsSep ";" favoriteApps}
  '';
  environment.systemPackages = [
    # Pins the apps to the panel, after what's already there. The name changes with the list,
    # so edits run it again.
    (updateScript "pins-${pinsHash}" (
      "const pins = ${builtins.toJSON pins};\n" + builtins.readFile ./plasma-pins.js
    ))
    # Battery percentage on the tray icon: a setting of the battery widget, with no global default.
    (updateScript "battery-percentage" (builtins.readFile ./plasma-battery.js))
  ];

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  hardware.bluetooth.enable = true;
  services.printing.enable = true;

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];
}
