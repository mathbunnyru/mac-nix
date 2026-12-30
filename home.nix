{ pkgs, user, ... }:
{
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    # Apps
    kdePackages.kamoso # camera
    libreoffice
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
    claude-code # telemetry off in apps.nix
    cmake
    llvmPackages_23.clang
    ninja
    nodejs # prek hooks use it; the Node prek downloads cannot run on NixOS
    prek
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
    # Through Plasma's logout, so apps quit cleanly:
    # a plain reboot kills Firefox before it saves its session.
    functions = {
      reboot = "test -z \"$argv\"; and qdbus org.kde.Shutdown /Shutdown logoutAndReboot 2>/dev/null; or command reboot $argv";
      poweroff = "test -z \"$argv\"; and qdbus org.kde.Shutdown /Shutdown logoutAndShutdown 2>/dev/null; or command poweroff $argv";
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
    pinentry.package = pkgs.pinentry-qt;
  };

  # Merged into an editable settings.json, so UI changes still work.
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
}
