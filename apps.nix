# System-wide apps: 1Password, Firefox, Thunderbird, rootless Docker, and telemetry opt-outs.
# The user's own apps and tools are in home.nix.
{
  config,
  lib,
  pkgs,
  user,
  ...
}:
{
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
    # With the NVIDIA GPU on, 1Password renders through nouveau and its window stays blank.
    package = lib.mkIf (!config.macbook.nvidiaOff) (
      pkgs._1password-gui.overrideAttrs (old: {
        preFixup = old.preFixup + ''
          wrapProgramShell $out/bin/1password --add-flags --disable-gpu
        '';
      })
    );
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
      # Quit (⌘Q / closing the last window) without the "close N tabs?" prompt.
      Preferences = {
        "browser.warnOnQuit" = {
          Value = false;
          Status = "locked";
        };
        "browser.warnOnQuitShortcut" = {
          Value = false;
          Status = "locked";
        };
        "browser.tabs.warnOnClose" = {
          Value = false;
          Status = "locked";
        };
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

  # No telemetry, for tools that honour these.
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
}
