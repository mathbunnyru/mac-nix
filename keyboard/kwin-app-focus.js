// KWin script, installed by keyboard/default.nix: on every focus change, tells app-focus.py
// which kind of app has focus ("terminal", "files" or ""), so ⌘ can send that app's shortcuts.
// keyboard/default.nix prepends `const apps = {...}` (window class → kind) and `const service = "..."`.
// API: https://develop.kde.org/docs/plasma/kwin/api/

function update(window) {
  const app = (window && apps[window.resourceClass]) || "";
  callDBus(service, "/", service, "SetApp", app);
}

workspace.windowActivated.connect(update);
update(workspace.activeWindow);
