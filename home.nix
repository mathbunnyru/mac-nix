# User environment (home-manager).
{ pkgs, user, ... }:
{
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    # Apps
    libreoffice
    vlc

    # CLI
    curl
    htop
    jq
    unzip
    wget
    yq-go

    # Dev
    python3
    uv
  ];

  programs.fish = {
    enable = true;
    interactiveShellInit = "set -g fish_greeting";
    shellAbbrs = {
      rebuild = "sudo nixos-rebuild switch --flake ~/mac-nix";
      update = "nix flake update --flake ~/mac-nix && sudo nixos-rebuild switch --flake ~/mac-nix";
    };
  };
  programs.starship.enable = true;
  programs.zoxide.enable = true;
  programs.fzf.enable = true;
  programs.bat.enable = true;
  programs.eza = {
    enable = true;
    git = true;
    icons = "auto";
  };
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = user.fullName;
        inherit (user) email;
      };
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
    };
  };

  programs.gh = {
    enable = true;
    settings.telemetry = "disabled";
  };

  # VSCodium: VS Code without Microsoft telemetry/branding.
  programs.vscodium = {
    enable = true;
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        mkhl.direnv
      ];
      userSettings = {
        "telemetry.telemetryLevel" = "off";
        "update.mode" = "none";
        "extensions.autoCheckUpdates" = false;
        "extensions.autoUpdate" = false;
        "workbench.enableExperiments" = false;
        "workbench.settings.enableNaturalLanguageSearch" = false;
        "editor.fontFamily" = "'JetBrainsMono Nerd Font', monospace";
      };
    };
  };

  # GNOME
  dconf.settings = {
    "org/gnome/desktop/privacy" = {
      report-technical-problems = false;
      send-software-usage-stats = false;
    };
    "org/gnome/system/location".enabled = false;
    "org/gnome/desktop/peripherals/touchpad" = {
      tap-to-click = true;
      natural-scroll = true;
    };
    "org/gnome/desktop/interface".show-battery-percentage = true;
  };
}
