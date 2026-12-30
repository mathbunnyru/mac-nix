// KWin script, installed by keyboard/default.nix: on every focus change, tells terminal-focus.py
// whether the focused window is a terminal, so ⌘ can send the terminal's shortcuts there.
// keyboard/default.nix prepends `const terminals = [...]` (window classes) and `const service = "..."`.
// API: https://develop.kde.org/docs/plasma/kwin/api/

function update(window) {
  const terminal = !!window && terminals.includes(window.resourceClass);
  callDBus(service, "/", service, "SetTerminal", terminal);
}

workspace.windowActivated.connect(update);
update(workspace.activeWindow);
