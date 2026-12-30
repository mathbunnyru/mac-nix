{ pkgs, user, ... }:
{
  # Needs the firmware set to boot on the Intel GPU, see README.
  macbook.nvidiaOff = true;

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
  # 24-hour clock, day-first dates, Monday weeks, A4, £.
  i18n.defaultLocale = "en_GB.UTF-8";
  # Metric units: Qt counts en_GB as imperial.
  i18n.extraLocaleSettings.LC_MEASUREMENT = "en_IE.UTF-8";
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
