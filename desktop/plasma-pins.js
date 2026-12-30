// Plasma update script, installed by desktop/default.nix: pins the favourite apps to every panel's
// task manager, after the launchers already there, and removes the unpinned ones.
// desktop/default.nix prepends `const pins = [...]` and `const unpins = [...]`.
// API: https://develop.kde.org/docs/plasma/scripting/

// The task manager's default launchers, while none are saved.
const defaults = [
  "applications:systemsettings.desktop",
  "applications:org.kde.discover.desktop",
  "preferred://filemanager",
  "preferred://browser",
];
panels().forEach((panel) =>
  ["org.kde.plasma.icontasks", "org.kde.plasma.taskmanager"].forEach((type) =>
    panel.widgets(type).forEach((widget) => {
      widget.currentConfigGroup = ["General"];
      const launchers = widget
        .readConfig("launchers", defaults)
        .filter((launcher) => !unpins.includes(launcher));
      widget.writeConfig(
        "launchers",
        launchers.concat(pins.filter((pin) => !launchers.includes(pin))),
      );
    }),
  ),
);
