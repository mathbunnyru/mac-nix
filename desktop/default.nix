{
  config,
  lib,
  pkgs,
  user,
  ...
}:
let
  # Pinned to the panel and added to the launcher's favourites.
  favoriteApps = [
    "com.onepassword.OnePassword.desktop"
    "org.kde.konsole.desktop"
    "org.kde.plasma-systemmonitor.desktop"
    "dev.zed.Zed.desktop"
  ];
  # Taken off the panel, where Plasma pins them by default.
  unpinnedApps = [ "org.kde.discover.desktop" ];
  # The launcher's defaults, minus Kontact and Discover, which aren't installed.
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
  services.displayManager.sddm.enable = true;
  # The LUKS passphrase already guards boot; the lock screen still asks.
  # Side effect: KWallet isn't unlocked at login and may prompt.
  services.displayManager.autoLogin = {
    enable = true;
    user = user.name;
  };
  services.desktopManager.plasma6.enable = true;
  programs.kde-pim.enable = false; # KMail, Kontact, Akonadi: Thunderbird instead
  # Discover can't install NixOS packages; it would only offer firmware updates (fwupdmgr does).
  environment.plasma6.excludePackages = [ pkgs.kdePackages.discover ];
  services.geoclue2.enable = false; # location services off (Plasma turns them on)

  # Defaults; per-device changes in System Settings win.
  environment.etc."xdg/kcminputrc".text = ''
    [Libinput][Defaults][Touchpad]
    TapToClick=true
    NaturalScroll=true
  '';

  # System Settings reads units from here, not from the environment.
  environment.etc."xdg/plasma-localerc".text = ''
    [Formats]
    LC_MEASUREMENT=${config.i18n.extraLocaleSettings.LC_MEASUREMENT}
  '';

  # No pop on volume change: each key repeat plays it as a new stream,
  # so holding the key pegs WirePlumber and the overlapping pops distort.
  environment.etc."xdg/plasmaparc".text = ''
    [General]
    AudioFeedback=false
  '';

  # Seeds a new profile's launcher favourites; read only while it has none.
  environment.etc."xdg/kicker-extra-favoritesrc".text = ''
    [General]
    IgnoreDefaults=true
    Prepend=${lib.concatStringsSep ";" launcherDefaults}
    Append=${lib.concatStringsSep ";" favoriteApps}
  '';
  # Names hash the pin lists and the battery script, so editing those runs them again.
  environment.etc.${updatePath "pins-${pinsHash}"}.text =
    "const pins = ${builtins.toJSON pins};\nconst unpins = ${builtins.toJSON unpins};\n"
    + builtins.readFile ./plasma-pins.js;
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
