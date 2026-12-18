# Desktop: KDE Plasma 6 on Wayland (KWin picks a HiDPI scale for the Retina panel),
# favourite apps, sound, Bluetooth, printing and fonts.
{
  config,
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
  # Taken off the panel, where Plasma pins them by default.
  unpinnedApps = [ "org.kde.discover.desktop" ];
  # The Application Launcher's default favourites that are kept, before favoriteApps.
  # Its defaults also have Kontact and Discover, which aren't installed.
  launcherDefaults = [
    "preferred://browser"
    "systemsettings.desktop"
    "org.kde.dolphin.desktop"
  ];
  pins = map (app: "applications:${app}") favoriteApps;
  unpins = map (app: "applications:${app}") unpinnedApps;
  pinsHash = builtins.substring 0 8 (builtins.hashString "sha256" (toString (pins ++ unpins)));
  batteryScript = builtins.readFile ./plasma-battery.js;
  batteryHash = builtins.substring 0 8 (builtins.hashString "sha256" batteryScript);

  # Plasma runs each update script once per user, at login, and remembers it by its path.
  # Not in systemPackages: that splits the shell package into symlinks,
  # which the lock screen rejects, so it never accepts the password.
  updatesProfile = "/etc/mac-nix-plasma";
  updatePath =
    name:
    "mac-nix-plasma/share/plasma/shells/org.kde.plasma.desktop/contents/updates/mac-nix-${name}.js";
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
  # Discover can't install NixOS packages; it would only offer firmware updates (fwupdmgr does).
  environment.plasma6.excludePackages = [ pkgs.kdePackages.discover ];
  services.geoclue2.enable = false; # location services off (Plasma turns them on)

  # Defaults for every touchpad. System Settings saves changes per device, which still win.
  environment.etc."xdg/kcminputrc".text = ''
    [Libinput][Defaults][Touchpad]
    TapToClick=true
    NaturalScroll=true
  '';

  # Metric units in System Settings → Region & Language too: it reads this file, not the
  # environment, so Measurements would show en_GB's imperial units.
  # Plasma also exports it at login. Picking another Region there replaces it.
  environment.etc."xdg/plasma-localerc".text = ''
    [Formats]
    LC_MEASUREMENT=${config.i18n.extraLocaleSettings.LC_MEASUREMENT}
  '';

  # Favourite apps. Plasma keeps both lists in the user's profile, so these only seed them.
  # The Application Launcher reads this once, when it has no favourites yet (a new profile).
  # IgnoreDefaults drops its built-in list, so the favourites are exactly Prepend + Append.
  environment.etc."xdg/kicker-extra-favoritesrc".text = ''
    [General]
    IgnoreDefaults=true
    Prepend=${lib.concatStringsSep ";" launcherDefaults}
    Append=${lib.concatStringsSep ";" favoriteApps}
  '';
  # Pins the apps to the panel, after what's already there, and unpins unpinnedApps.
  # The name changes with the lists, so edits run it again.
  environment.etc.${updatePath "pins-${pinsHash}"}.text =
    "const pins = ${builtins.toJSON pins};\nconst unpins = ${builtins.toJSON unpins};\n"
    + builtins.readFile ./plasma-pins.js;
  # Battery percentage on the tray icon: a setting of the battery widget, with no global default.
  # The name changes with the script, so edits run it again.
  environment.etc.${updatePath "battery-${batteryHash}"}.text = batteryScript;
  # Last XDG data dir: before the system profile, Plasma takes it for the whole shell.
  environment.profiles = lib.mkOrder 2000 [ updatesProfile ];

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
