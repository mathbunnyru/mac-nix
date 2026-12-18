{
  config,
  lib,
  pkgs,
  user,
  ...
}:
{
  # Also covers home.nix; lists from all modules merge.
  nixpkgs.config.allowUnfreePackages = [
    "1password"
    "1password-cli"
    "claude-code"
  ];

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
      # No "close N tabs?" prompt on ⌘Q.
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

  # Docker access isn't root access.
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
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
