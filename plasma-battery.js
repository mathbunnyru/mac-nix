// Plasma update script, installed by desktop.nix: shows the charge percentage on the
// battery icon. The battery widget lives in the system tray, which keeps its widgets'
// settings under its own config group, so this edits the widget's saved settings.
// The tray only creates the widget after update scripts have run, so a brand-new profile
// has no settings to edit yet: there, turn it on by hand once.
// panels() and the config methods: https://develop.kde.org/docs/plasma/scripting/

panels().forEach((panel) =>
  panel.widgets("org.kde.plasma.systemtray").forEach((tray) => {
    tray.currentConfigGroup = ["Applets"];
    // configGroups follows currentConfigGroup, so copy the IDs before moving into each one.
    Array.from(tray.configGroups).forEach((id) => {
      tray.currentConfigGroup = ["Applets", id];
      if (tray.readConfig("plugin") === "org.kde.plasma.battery") {
        tray.currentConfigGroup = ["Applets", id, "Configuration", "General"];
        tray.writeConfig("showPercentage", true);
      }
    });
  }),
);
