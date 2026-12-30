// Plasma update script, installed by desktop/default.nix: battery percentage on the tray icon.
// The tray creates the widget only after update scripts run,
// so on a brand-new profile turn it on by hand once.
// API: https://develop.kde.org/docs/plasma/scripting/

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
