import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root

    layerNamespacePlugin: "voxtype"

    _visibilityOverride: true
    _visibilityOverrideValue: !root.isHiddenByTimeout && root.statusClass !== "stopped"

    property string statusText: "🎙️"
    property string statusClass: "idle"
    property bool isHiddenByTimeout: false

    // Settings
    property real refreshInterval: pluginData.refreshInterval !== undefined ? pluginData.refreshInterval : 1.0
    property string iconTheme: pluginData.iconTheme !== undefined ? pluginData.iconTheme : "nerd-font"
    property bool hideIdleOnTimeout: pluginData.hideIdleOnTimeout === "true"
    property real idleTimeout: pluginData.idleTimeout !== undefined ? pluginData.idleTimeout : 10.0

    onRefreshIntervalChanged: {
        if (refreshTimer) {
            refreshTimer.interval = refreshInterval * 1000;
        }
    }

    onIconThemeChanged: {
        fetchStatus();
    }

    onStatusClassChanged: {
        if (statusClass === "idle") {
            if (root.hideIdleOnTimeout) {
                idleHideTimer.restart();
            }
        } else {
            idleHideTimer.stop();
            root.isHiddenByTimeout = false;
        }
    }

    onHideIdleOnTimeoutChanged: {
        if (!hideIdleOnTimeout) {
            idleHideTimer.stop();
            root.isHiddenByTimeout = false;
        } else if (statusClass === "idle") {
            idleHideTimer.restart();
        }
    }

    onIdleTimeoutChanged: {
        idleHideTimer.interval = idleTimeout * 1000;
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
                    root.statusClass = status.class || status.alt || "idle";
                } catch (e) {
                    console.error("Voxtype: Failed to parse status:", e, stdout);
                }
            } else {
                console.error("Voxtype: Command failed with exit code:", exitCode);
            }
        }, 100);
    }

    function toggleRecording() {
        const command = ["voxtype", "record", "toggle"];
        Proc.runCommand("voxtype.toggle", command, (stdout, exitCode) => {
            fetchStatus();
        }, 100);
    }

    property var idleHideTimer: Timer {
        interval: root.idleTimeout * 1000
        running: false
        repeat: false
        onTriggered: {
            if (root.hideIdleOnTimeout) {
                root.isHiddenByTimeout = true;
            }
        }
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

    function pillIcon() {
        switch (root.statusClass) {
        case "recording":
            return "mic";
        case "transcribing":
            return "graphic_eq";
        case "stopped":
            return "mic_off";
        default:
            return "mic";
        }
    }

    function pillColor() {
        switch (root.statusClass) {
        case "recording":
            return Theme.error;
        case "transcribing":
            return Theme.primary;
        case "stopped":
            return Theme.error;
        default:
            return Theme.primary;
        }
    }

    horizontalBarPill: Component {
        Item {
            width: root.iconSize || 24
            height: parent.height

            DankIcon {
                id: hIcon
                name: root.pillIcon()
                size: root.iconSize || 24
                color: root.pillColor()
                anchors.verticalCenter: parent.verticalCenter

                SequentialAnimation on opacity {
                    running: root.statusClass === "recording"
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 0.35; duration: 600 }
                    NumberAnimation { from: 0.35; to: 1; duration: 600 }
                    onRunningChanged: if (!running) hIcon.opacity = 1
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        const command = ["systemctl", "--user", "restart", "voxtype"];
                        Proc.runCommand("voxtype.restart", command, () => {
                            root.fetchStatus();
                        }, 100);
                    } else {
                        root.toggleRecording();
                    }
                }
            }
        }
    }

    verticalBarPill: Component {
        Item {
            width: parent.width
            height: root.iconSize || 24

            DankIcon {
                id: vIcon
                name: root.pillIcon()
                size: root.iconSize || 24
                color: root.pillColor()
                anchors.horizontalCenter: parent.horizontalCenter

                SequentialAnimation on opacity {
                    running: root.statusClass === "recording"
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 0.35; duration: 600 }
                    NumberAnimation { from: 0.35; to: 1; duration: 600 }
                    onRunningChanged: if (!running) vIcon.opacity = 1
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        const command = ["systemctl", "--user", "restart", "voxtype"];
                        Proc.runCommand("voxtype.restart", command, () => {
                            root.fetchStatus();
                        }, 100);
                    } else {
                        root.toggleRecording();
                    }
                }
            }
        }
    }
}
