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
in
{
  # MacBookPro11,3 only: see README before enabling.
  macbook.nvidiaOff = false;

  # --- Boot ---
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # Readable TTY / LUKS prompt on the Retina panel.
  console = {
    earlySetup = true;
    font = "ter-v32n";
    packages = [ pkgs.terminus_font ];
  };

  zramSwap.enable = true;

  # --- Network & locale ---
  networking.hostName = "macbook";
  networking.networkmanager.enable = true;
  i18n.defaultLocale = "en_US.UTF-8";
  # Metric units (°C, km, hPa, e.g. in Plasma's Weather Report) and A4 paper.
  # en_IE, not en_GB: Qt counts the UK as imperial, so en_GB would still show °F.
  i18n.extraLocaleSettings = {
    LC_MEASUREMENT = "en_IE.UTF-8";
    LC_PAPER = "en_IE.UTF-8";
  };
  time.timeZone = "Europe/London";

  # --- Desktop: KDE Plasma 6 (Wayland; KWin picks a HiDPI scale for the Retina panel) ---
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
  # Plasma runs each update script once per user, at login. This one pins the apps to the
  # panel after what's already there. The name changes with the list, so edits run it again.
  environment.systemPackages = [
    (pkgs.writeTextDir "share/plasma/shells/org.kde.plasma.desktop/contents/updates/mac-nix-pins-${pinsHash}.js" ''
      const pins = ${builtins.toJSON pins};
      // The task manager's default launchers, while none are saved.
      const defaults = [
        "applications:systemsettings.desktop",
        "applications:org.kde.discover.desktop",
        "preferred://filemanager",
        "preferred://browser",
      ];
      panels().forEach((panel) =>
        ["org.kde.plasma.icontasks", "org.kde.plasma.taskmanager"].forEach((type) =>
          panel.widgets(type).forEach((widget) => {
            widget.currentConfigGroup = ["General"];
            const launchers = widget.readConfig("launchers", defaults);
            widget.writeConfig("launchers", launchers.concat(pins.filter((pin) => !launchers.includes(pin))));
          }),
        ),
      );
    '')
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

  # --- Users ---
  users.users.${user.name} = {
    isNormalUser = true;
    description = user.fullName;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    shell = pkgs.fish;
  };
  programs.fish.enable = true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit user; };
    users.${user.name} = import ./home.nix;
  };

  # --- Apps ---
  # Unfree apps, here and in home.nix. Lists from every module add up (see hardware.nix).
  nixpkgs.config.allowUnfreePackages = [
    "1password"
    "1password-cli"
    "claude-code"
  ];

  # The CLI and browser extension can unlock with the 1Password app via the system password.
  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ user.name ];
  };

  programs.firefox = {
    enable = true;
    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      DisableFeedbackCommands = true;
      DontCheckDefaultBrowser = true;
      EnableTrackingProtection = {
        Value = true;
        Cryptomining = true;
        Fingerprinting = true;
      };
      FirefoxHome = {
        SponsoredTopSites = false;
        SponsoredPocket = false;
        Pocket = false;
      };
      FirefoxSuggest = {
        SponsoredSuggestions = false;
        ImproveSuggest = false;
      };
      UserMessaging = {
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        MoreFromMozilla = false;
        SkipOnboarding = true;
      };
      ExtensionSettings."uBlock0@raymondhill.net" = {
        installation_mode = "force_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
      };
    };
  };

  programs.thunderbird = {
    enable = true;
    policies = {
      DisableTelemetry = true;
      DisableFeedbackCommands = true;
    };
  };

  # Rootless: the daemon runs as the user (started at login), so Docker access isn't root access.
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true; # DOCKER_HOST → $XDG_RUNTIME_DIR/docker.sock
  };

  # --- No telemetry (for tools that honour these) ---
  environment.sessionVariables = {
    DO_NOT_TRACK = "1";
    GH_TELEMETRY = "false";
    DOTNET_CLI_TELEMETRY_OPTOUT = "1";
    NEXT_TELEMETRY_DISABLED = "1";
    HF_HUB_DISABLE_TELEMETRY = "1";
    CHECKPOINT_DISABLE = "1"; # HashiCorp tools
    DISABLE_TELEMETRY = "1"; # Claude Code
    DISABLE_ERROR_REPORTING = "1"; # Claude Code
  };

  # --- Nix ---
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.channel.enable = false;
  nix.optimise.automatic = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  system.stateVersion = "26.11";
}
