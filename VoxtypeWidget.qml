import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    layerNamespacePlugin: "voxtype"

    property string statusText: "🎙️"

    // Settings
    property real refreshInterval: pluginData.refreshInterval !== undefined ? pluginData.refreshInterval : 1.0
    property string iconTheme: pluginData.iconTheme !== undefined ? pluginData.iconTheme : "nerd-font"

    onRefreshIntervalChanged: {
        if (refreshTimer) {
            refreshTimer.interval = refreshInterval * 1000;
        }
    }

    onIconThemeChanged: {
        fetchStatus();
    }

    function fontFamilyForIconTheme(theme) {
        switch (theme) {
        case "material":
            return "Material Design Icons";
        case "phosphor":
            return "Phosphor Icons";
        case "codicons":
            return "VS Code Codicons";
        case "omarchy":
            return "Omarchy font";
        default:
            return "JetBrainsMono Nerd Font, FiraCode Nerd Font, Hack Nerd Font, monospace";
        }
    }

    function fetchStatus() {
        const command = ["voxtype", "status", "--format", "json", "--icon-theme", root.iconTheme];
        Proc.runCommand("voxtype.status", command, (stdout, exitCode) => {
            if (exitCode === 0) {
                try {
                    const status = JSON.parse(stdout.trim());
                    root.statusText = status.text || "🎙️";
                } catch (e) {
                    console.error("Voxtype: Failed to parse status:", e, stdout);
                }
            } else {
                console.error("Voxtype: Command failed with exit code:", exitCode);
            }
        }, 100);
    }

    property var refreshTimer: Timer {
        interval: root.refreshInterval * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.fetchStatus()
    }

    Component.onCompleted: {
        fetchStatus();
    }

    horizontalBarPill: Component {
        StyledText {
            text: root.statusText
            font.family: root.fontFamilyForIconTheme(root.iconTheme)
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.widgetTextColor || Theme.surfaceText
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    verticalBarPill: Component {
        StyledText {
            text: root.statusText
            font.family: root.fontFamilyForIconTheme(root.iconTheme)
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.widgetTextColor || Theme.surfaceText
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
}
