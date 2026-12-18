# Mac-style shortcuts, remapped system-wide by kanata (every keyboard, also in the TTY).
# ⌘ acts as Ctrl, so ⌘C/⌘V/⌘T/⌘W/⌘Q… work in apps; the physical Ctrl key stays Ctrl.
# In the terminal ⌘C is therefore Ctrl+C (interrupt): copy and paste there are Ctrl+Shift+C/V.
# kanata's syntax: https://github.com/jtroo/kanata/blob/main/docs/config.adoc
# The config is checked with `kanata --check` when the system is built.
{
  services.kanata = {
    enable = true;
    keyboards.mac = {
      extraDefCfg = "process-unmapped-keys yes";
      config = ''
        ;; Super, held from ⌘Tab until ⌘ is released, so KWin's window switcher stays open.
        (defvirtualkeys
          switcher lmet)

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
          ;; ⌃⌘Q locks the screen, ⌃⌘F toggles full screen.
          q (fork q (unmod lmet l) (lctl))
          f (fork f (unmod f11) (lctl))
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

  # ⌥⌫ sends Ctrl+Backspace, which terminals like Konsole pass on as Ctrl+H.
  # Make that delete a word in fish too, like Alt+Backspace.
  programs.fish.interactiveShellInit = "bind ctrl-h backward-kill-word";
}
