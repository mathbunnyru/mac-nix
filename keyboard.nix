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
        ;; Super, held from ⌘Tab until ⌘ is released, so GNOME's app switcher stays open.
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
          ralt @opt)

        ;; ⌘ + any key not listed here sends Ctrl + that key.
        ;; (unmod (rctl) …) lets go of Ctrl for one key but keeps Shift, so ⌘⇧← selects to the line start.
        (deflayermap (cmd)
          ;; ⌘Tab app switcher
          tab (multi (release-key rctl) (on-press press-vkey switcher) lmet tab)
          ;; ⌘` next window of the same app, or the previous app while the switcher is open
          grv (switch
                ((input virtual switcher)) (multi lsft tab) break
                () (unmod (rctl) lalt f6) break)
          ;; ⌘Space search: GNOME's app grid, type to search
          spc (unmod (rctl) lmet a)
          ;; ⌘H hide, ⌘M minimise: both minimise
          h (unmod (rctl) lmet h)
          m (unmod (rctl) lmet h)
          ;; ⌘←/→ line start / end, ⌘↑/↓ document start / end
          left (unmod (rctl) home)
          rght (unmod (rctl) end)
          up home
          down end
          ;; ⌘1…⌘9 pick a tab, which is Alt+1…9 in Firefox, Zed and GNOME Console on Linux.
          ;; ⌘⇧3 saves a screenshot of the whole screen, ⌘⇧4 and ⌘⇧5 open GNOME's screenshot tool.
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

  # ⌥⌫ sends Ctrl+Backspace, which terminals like GNOME Console pass on as Ctrl+H.
  # Make that delete a word in fish too, like Alt+Backspace.
  programs.fish.interactiveShellInit = "bind ctrl-h backward-kill-word";
}
