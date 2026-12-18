# Mac-style shortcuts, remapped system-wide by kanata (every keyboard, also in the TTY).
# ⌘ acts as Ctrl, so ⌘C/⌘V/⌘T/⌘W/⌘Q… work in apps; the physical Ctrl key stays Ctrl.
# In a terminal, Ctrl + key belongs to the shell, so there ⌘ sends the terminal's own shortcuts
# (Ctrl+Shift + key): ⌘C copies, ⌘W closes the tab. Ctrl+C still interrupts.
# kanata's syntax: https://github.com/jtroo/kanata/blob/main/docs/config.adoc
# The config is checked with `kanata --check` when the system is built.
{ pkgs, ... }:
let
  # Window classes of the terminals, whose shortcuts are Ctrl+Shift + key.
  terminals = [ "org.kde.konsole" ];
  # Where kanata listens (on 127.0.0.1) for which window has focus.
  port = 6666;
  service = "io.github.mathbunnyru.MacNix.TerminalFocus";

  # KWin runs this at login (EnabledByDefault), and it reports each focus change to terminalFocus.
  kwinScript = pkgs.runCommand "mac-nix-terminal-focus" { } ''
    dir=$out/share/kwin/scripts/mac-nix-terminal-focus
    mkdir -p $dir/contents/code
    cp ${
      pkgs.writeText "metadata.json" (
        builtins.toJSON {
          KPackageStructure = "KWin/Script";
          X-Plasma-API = "javascript";
          KPlugin = {
            Id = "mac-nix-terminal-focus";
            Name = "Terminal focus for kanata";
            Description = "Tells kanata when a terminal has focus (mac-nix keyboard.nix)";
            EnabledByDefault = true;
          };
        }
      )
    } $dir/metadata.json
    cp ${
      pkgs.writeText "main.js" (
        "const terminals = ${builtins.toJSON terminals};\nconst service = \"${service}\";\n"
        + builtins.readFile ./kwin-terminal-focus.js
      )
    } $dir/contents/code/main.js
  '';
  # Passes it on to kanata, which holds its `terminal` virtual key down while a terminal has focus.
  terminalFocus = pkgs.writers.writePython3 "terminal-focus" {
    libraries = [ pkgs.python3Packages.dbus-fast ];
    flakeIgnore = [ "E501" ]; # line length
  } (builtins.readFile ./terminal-focus.py);
in
{
  environment.systemPackages = [ kwinScript ];

  systemd.user.services.terminal-focus = {
    description = "Tell kanata when a terminal has focus";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${terminalFocus} ${service} ${toString port}";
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
          ;; Held while a terminal has focus (see terminalFocus): does nothing itself.
          terminal XX)

        ;; In a terminal Ctrl+Shift + key, elsewhere Ctrl + key (⌘ already holds Ctrl).
        (deftemplate term (key)
          (switch ((input virtual terminal)) (multi lsft $key) break () $key break))

        (defalias
          ;; ⌘ holds right Ctrl, which tells it apart from the physical (left) Ctrl key.
          cmd (multi rctl (layer-while-held cmd) (on-release release-vkey switcher))
          ;; ⌥ holds Alt.
          opt (multi lalt (layer-while-held opt)))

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
          ;; ⌘H hide, ⌘M minimise: both minimise
          h (unmod (rctl) lmet pgdn)
          m (unmod (rctl) lmet pgdn)
          ;; ⌘←/→ line start / end, ⌘↑/↓ document start / end
          left (unmod (rctl) home)
          rght (unmod (rctl) end)
          up home
          down end
          ;; ⌘1…⌘9 pick a tab, which is Alt+1…9 in Firefox, Zed and Konsole on Linux.
          ;; ⌘⇧3 screenshots the whole screen, ⌘⇧4 and ⌘⇧5 open Spectacle to pick a region.
          1 (unmod (rctl) lalt 1)
          2 (unmod (rctl) lalt 2)
          3 (fork (unmod (rctl) lalt 3) (unmod (rctl) sys) (lsft rsft))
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
          ;; ⌃⌘Q locks the screen, ⌃⌘F toggles full screen.
          q (fork (t! term q) (unmod lmet l) (lctl))
          f (fork (t! term f) (unmod f11) (lctl))
          ;; ⌘⇧[ and ⌘⇧] switch to the previous / next tab.
          lbrc (fork lbrc (unmod (lsft rsft) pgup) (lsft rsft))
          rbrc (fork rbrc (unmod (lsft rsft) pgdn) (lsft rsft)))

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
