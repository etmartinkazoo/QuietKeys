// Lay out the panel that holds the task manager.
var pinned = [
    "org.kde.dolphin",
    "com.mitchellh.ghostty",
    "grok-bot",
    "org.mozilla.Thunderbird",
    "org.ladybird.Ladybird",
    "firefox"
];

panels().forEach(function (panel) {
    panel.widgets("org.kde.plasma.kickoff").forEach(function (menu) {
        menu.currentConfigGroup = ["General"];
        menu.writeConfig("icon", "quietkeys"); // in dotfiles/icons
        menu.reloadConfig();
    });

    var tasks = panel.widgets("org.kde.plasma.icontasks");
    if (tasks.length === 0) {
        return;
    }
    tasks[0].currentConfigGroup = ["General"];
    tasks[0].writeConfig("launchers", pinned.map(function (app) {
        return "applications:" + app + ".desktop";
    }));
    tasks[0].reloadConfig();

    var pager = panel.widgets("org.kde.plasma.pager")[0]
        || panel.addWidget("org.kde.plasma.pager");
    pager.currentConfigGroup = ["General"];
    pager.writeConfig("displayedText", 0); // 0 number, 1 name, 2 none
    pager.reloadConfig();

    // Put it left of the tray. Moving it shifts everything after it left by one.
    var tray = panel.widgets("org.kde.plasma.systemtray")[0];
    if (tray) {
        var before = pager.index >= 0 && pager.index < tray.index;
        pager.index = tray.index - (before ? 1 : 0);
    }
});
