{ pkgs, user, ... }:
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
