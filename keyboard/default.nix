# Mac-style shortcuts via kanata, system-wide.
# ⌘ acts as Ctrl; the Ctrl key stays Ctrl.
# In a terminal, ⌘ sends its Ctrl+Shift shortcuts instead, so Ctrl+C still interrupts.
# In Dolphin, ⌘ sends Finder's shortcuts.
# Syntax: https://github.com/jtroo/kanata/blob/main/docs/config.adoc
{ pkgs, ... }:
let
  # Window class → kind, each a kanata virtual key held while such an app has focus.
  apps = {
    "org.kde.konsole" = "terminal"; # shortcuts are Ctrl+Shift + key
    "org.kde.dolphin" = "files";
  };
  # Where kanata listens (on 127.0.0.1) for which app has focus.
  port = 6666;
  service = "io.github.mathbunnyru.MacNix.AppFocus";

  # KWin runs this at login (EnabledByDefault), and it reports each focus change to appFocus.
  kwinScript = pkgs.runCommand "mac-nix-app-focus" { } ''
    dir=$out/share/kwin/scripts/mac-nix-app-focus
    mkdir -p $dir/contents/code
    cp ${
      pkgs.writeText "metadata.json" (
        builtins.toJSON {
          KPackageStructure = "KWin/Script";
          X-Plasma-API = "javascript";
          KPlugin = {
            Id = "mac-nix-app-focus";
            Name = "App focus for kanata";
            Description = "Tells kanata which kind of app has focus (mac-nix keyboard/default.nix)";
            EnabledByDefault = true;
          };
        }
      )
    } $dir/metadata.json
    cp ${
      pkgs.writeText "main.js" (
        "const apps = ${builtins.toJSON apps};\nconst service = \"${service}\";\n"
        + builtins.readFile ./kwin-app-focus.js
      )
    } $dir/contents/code/main.js
  '';
  # Dolphin's Empty Trash is only a button, so ⌘⇧⌫ there sends this global shortcut instead.
  # No NoDisplay: KDE then ignores the shortcut (and no launcher lists share/kglobalaccel).
  emptyTrash = pkgs.writeTextDir "share/kglobalaccel/mac-nix-empty-trash.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=Empty Trash
    Exec=${pkgs.writeShellScript "empty-trash" ''
      ${pkgs.kdePackages.kdialog}/bin/kdialog --title "Empty Trash" \
        --warningcontinuecancel "Permanently erase the items in the Trash?" \
        --continue-label "Empty Trash" &&
        ${pkgs.kdePackages.kio}/bin/ktrash6 --empty
    ''}
    X-KDE-Shortcuts=Meta+Ctrl+Shift+Backspace
  '';
  # Passes it on to kanata, which holds that app's virtual key down while it has focus.
  appFocus = pkgs.writers.writePython3 "app-focus" {
    libraries = [ pkgs.python3Packages.dbus-fast ];
    flakeIgnore = [ "E501" ]; # line length
  } (builtins.readFile ./app-focus.py);
in
{
  environment.systemPackages = [
    kwinScript
    emptyTrash
  ];

  systemd.user.services.app-focus = {
    description = "Tell kanata which kind of app has focus";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${appFocus} ${service} ${toString port}";
      Restart = "on-failure";
    };
  };

  services.kanata = {
    enable = true;
    keyboards.mac = {
      inherit port;
      extraDefCfg = "process-unmapped-keys yes";
      config = ''
        (defvirtualkeys
          ;; Super, held from ⌘Tab until ⌘ is released, so KWin's window switcher stays open.
          switcher lmet
          ;; Held while such an app has focus (see appFocus): do nothing themselves.
          terminal XX
          files XX)

        ;; In a terminal Ctrl+Shift + key, elsewhere Ctrl + key (⌘ already holds Ctrl).
        (deftemplate term (key)
          (switch ((input virtual terminal)) (multi lsft $key) break () $key break))
        ;; Nothing in a terminal, where Ctrl + key would suspend the program or close the shell.
        (deftemplate no-term (key)
          (switch ((input virtual terminal)) XX break () $key break))
        ;; $action in Dolphin, $else elsewhere.
        (deftemplate files (action else)
          (switch ((input virtual files)) $action break () $else break))

        (defalias
          ;; ⌘ holds right Ctrl, which tells it apart from the physical (left) Ctrl key.
          cmd (multi rctl (layer-while-held cmd) (on-release release-vkey switcher))
          opt (multi lalt (layer-while-held opt))
          ;; ⌘H hide, ⌘M minimise: both minimise
          minimise (unmod (rctl) lmet pgdn))

        (defsrc)

        (deflayermap (base)
          lmet @cmd
          rmet @cmd
          lalt @opt
          ralt @opt
          ;; F4, the Launchpad key, is Super: tapped alone it opens Plasma's Application Launcher.
          ;; Fn+F4 is still F4.
          🎛 lmet)

        ;; ⌘ + any key not listed here sends Ctrl + that key.
        ;; In a terminal: ⌘C/⌘V copy and paste, ⌘T/⌘N new tab / window, ⌘W/⌘Q close the tab /
        ;; window, ⌘F find, ⌘K clear. Konsole's shortcuts, all Ctrl+Shift + key.
        ;; In Dolphin: ⌘↑ parent folder, ⌘↓ open, ⌘⌫ move to Trash, ⌘⇧⌫ empty it, ⌘[ / ⌘] back / forward,
        ;; ⌘I properties, ⌘⇧. hidden files, ⌘⇧G go to folder, ⌘⇧H home, ⌘1/2/3 views, ⌘, settings.
        ;; Dolphin's own ⌘⇧N new folder and ⌘D duplicate already match Finder.
        ;; (unmod (rctl) …) lets go of Ctrl for one key but keeps Shift, so ⌘⇧← selects to the line start.
        (deflayermap (cmd)
          ;; ⌘Tab window switcher
          tab (multi (release-key rctl) (on-press press-vkey switcher) lmet tab)
          ;; ⌘` next window of the same app, or the previous window while the switcher is open
          grv (switch
                ((input virtual switcher)) (multi lsft tab) break
                () (unmod (rctl) lmet grv) break)
          ;; ⌘Space search: KRunner
          spc (unmod (rctl) lalt spc)
          h (t! files (fork @minimise (unmod (rctl lsft rsft) lalt home) (lsft rsft)) @minimise)
          m @minimise
          ;; ⌘←/→ line start / end, ⌘↑/↓ document start / end
          left (unmod (rctl) home)
          rght (unmod (rctl) end)
          up (t! files (unmod (rctl) lalt up) home)
          down (t! files (unmod (rctl) ret) end)
          bspc (t! files (fork (unmod (rctl) del) (unmod (rctl lsft rsft) lmet lctl lsft bspc) (lsft rsft)) bspc)
          ;; ⌘1…⌘9 pick a tab, which is Alt+1…9 in Firefox, Zed, Konsole and Dolphin on Linux.
          ;; ⌘⇧3 screenshots the whole screen, ⌘⇧4 and ⌘⇧5 open Spectacle to pick a region.
          1 (t! files 1 (unmod (rctl) lalt 1))
          2 (t! files 2 (unmod (rctl) lalt 2))
          3 (fork (t! files 3 (unmod (rctl) lalt 3)) (unmod (rctl) sys) (lsft rsft))
          4 (fork (unmod (rctl) lalt 4) (unmod sys) (lsft rsft))
          5 (fork (unmod (rctl) lalt 5) (unmod sys) (lsft rsft))
          6 (unmod (rctl) lalt 6)
          7 (unmod (rctl) lalt 7)
          8 (unmod (rctl) lalt 8)
          9 (unmod (rctl) lalt 9)
          c (t! term c)
          v (t! term v)
          t (t! term t)
          n (t! term n)
          w (t! term w)
          k (t! term k)
          z (t! no-term z)
          d (t! no-term d)
          i (t! files (unmod (rctl) lalt ret) i)
          g (t! files (fork g (unmod (lsft rsft) l) (lsft rsft)) g)
          . (t! files (fork . (unmod (rctl lsft rsft) lalt .) (lsft rsft)) .)
          , (t! files (multi lsft ,) ,)
          ;; ⌃⌘Q locks the screen, ⌃⌘F toggles full screen.
          q (fork (t! term q) (unmod lmet l) (lctl))
          f (fork (t! term f) (unmod f11) (lctl))
          ;; ⌘⇧[ and ⌘⇧] switch to the previous / next tab.
          lbrc (fork (t! files (unmod (rctl) lalt left) lbrc) (unmod (lsft rsft) pgup) (lsft rsft))
          rbrc (fork (t! files (unmod (rctl) lalt rght) rbrc) (unmod (lsft rsft) pgdn) (lsft rsft)))

        ;; ⌥ stays Alt, except moving and deleting by word.
        (deflayermap (opt)
          left (unmod (lalt) lctl left)
          rght (unmod (lalt) lctl rght)
          bspc (unmod (lalt) lctl bspc)
          del (unmod (lalt) lctl del))
      '';
    };
  };

  # English and Russian layouts, switched with Ctrl+Space like on a Mac (⌘Space stays KRunner).
  # Plasma's default switch is Meta+Alt+K, and on Wayland it ignores services.xserver.xkb.
  # These are defaults: System Settings → Keyboard saves the user's own, which win.
  environment.etc."xdg/kxkbrc".text = ''
    [Layout]
    Use=true
    LayoutList=us,ru
    VariantList=,
    Options=grp:ctrl_space_toggle
    ResetOldOptions=true
  '';

  # ⌥⌫ sends Ctrl+Backspace, which terminals like Konsole pass on as Ctrl+H.
  # Make that delete a word in fish too, like Alt+Backspace.
  programs.fish.interactiveShellInit = "bind ctrl-h backward-kill-word";
}
