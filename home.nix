# User environment (home-manager).
{ pkgs, user, ... }:
{
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    # Apps
    libreoffice
    notion-electron # Notion has no Linux app; this community wrapper opens notion.so
    vlc

    # CLI
    curl
    htop
    jq
    tig
    unzip
    wget
    yq-go

    # Dev
    ccache
    claude-code # telemetry off in configuration.nix
    cmake
    llvmPackages_23.clang
    ninja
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

  programs.gpg.enable = true;
  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-gnome3; # passphrase prompts as GNOME dialogs
  };

  # Zed. Settings are merged into an editable settings.json, so UI changes still work.
  # The Iris Pro's Vulkan support is incomplete; Zed falls back to OpenGL there.
  programs.zed-editor = {
    enable = true;
    extensions = [ "nix" ];
    extraPackages = [ pkgs.nixd ];
    userSettings = {
      telemetry = {
        diagnostics = false;
        metrics = false;
      };
      languages.Nix.language_servers = [
        "nixd"
        "!nil"
      ];
      cli_default_open_behavior = "new_window";
      project_panel.dock = "left";
      outline_panel.dock = "left";
      collaboration_panel.dock = "left";
      git_panel.dock = "left";
      agent.dock = "right";
      ui_font_size = 16;
      buffer_font_size = 15;
      theme = {
        mode = "dark";
        light = "One Light";
        dark = "One Dark";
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
