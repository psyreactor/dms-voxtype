import QtCore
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
    _visibilityOverrideValue: !root.isHiddenByTimeout && (root.meetingActive || root.statusClass !== "stopped")

    property string statusText: "🎙️"
    property string statusClass: "idle"
    property bool meetingActive: false
    property bool meetingPaused: false
    property int meetingRequestGeneration: 0
    property bool isHiddenByTimeout: false

    // Settings
    property real refreshInterval: pluginData.refreshInterval !== undefined ? pluginData.refreshInterval : 1.0
    property string iconTheme: pluginData.iconTheme !== undefined ? pluginData.iconTheme : "nerd-font"
    property bool hideIdleOnTimeout: pluginData.hideIdleOnTimeout === "true"
    property real idleTimeout: pluginData.idleTimeout !== undefined ? pluginData.idleTimeout : 10.0

    function asBool(v, defaultValue) {
        if (v === undefined || v === null)
            return defaultValue;
        if (typeof v === "boolean")
            return v;
        if (typeof v === "string")
            return v.toLowerCase() === "true";
        return !!v;
    }

    // Themes whose "transcribing" glyph is a spinner (safe to rotate)
    readonly property var spinnerThemes: ["nerd-font", "material", "phosphor", "codicons"]
    readonly property bool iconIsSpinner: root.spinnerThemes.indexOf(root.iconTheme) !== -1

    // Recording equalizer (live mic level via cava)
    property bool showRecordingBars: asBool(pluginData.showRecordingBars, true)
    readonly property bool recording: root.statusClass === "recording"
    property var micValues: [0, 0, 0, 0, 0, 0]
    property bool cavaAvailable: false

    readonly property int barCount: 6
    readonly property real barMinH: 3
    readonly property real barMaxH: root.iconSize

    readonly property string _confPath: `${Paths.strip(StandardPaths.writableLocation(StandardPaths.TempLocation))}/dms-voxtype-cava-${Date.now()}-${Math.floor(Math.random() * 1000000)}.conf`

    onRefreshIntervalChanged: {
        if (refreshTimer) {
            refreshTimer.interval = refreshInterval * 1000;
        }
    }

    onIconThemeChanged: {
        fetchStatus();
    }

    onStatusClassChanged: {
        if (statusClass === "idle" && !root.meetingActive) {
            if (root.hideIdleOnTimeout) {
                idleHideTimer.restart();
            }
        } else {
            idleHideTimer.stop();
            root.isHiddenByTimeout = false;
        }
    }

    onMeetingActiveChanged: {
        if (meetingActive) {
            idleHideTimer.stop();
            root.isHiddenByTimeout = false;
        } else if (statusClass === "idle" && root.hideIdleOnTimeout) {
            idleHideTimer.restart();
        }
    }

    onHideIdleOnTimeoutChanged: {
        if (!hideIdleOnTimeout) {
            idleHideTimer.stop();
            root.isHiddenByTimeout = false;
        } else if (statusClass === "idle" && !root.meetingActive) {
            idleHideTimer.restart();
        } else {
            idleHideTimer.stop();
            root.isHiddenByTimeout = false;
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

    function refreshMeeting() {
        const requestGeneration = ++root.meetingRequestGeneration;
        Proc.runCommand(null, ["voxtype", "meeting", "status"], (stdout, exitCode) => {
            if (requestGeneration !== root.meetingRequestGeneration)
                return;
            const text = (stdout || "").toLowerCase();
            const status = text.match(/^meeting status:\s*(recording|paused)\s*$/m);
            root.meetingActive = exitCode === 0 && status !== null;
            root.meetingPaused = root.meetingActive && status[1] === "paused";
        }, 0);
    }

    property var idleHideTimer: Timer {
        interval: root.idleTimeout * 1000
        running: false
        repeat: false
        onTriggered: {
            if (root.hideIdleOnTimeout && root.statusClass === "idle" && !root.meetingActive) {
                root.isHiddenByTimeout = true;
            }
        }
    }

    property var refreshTimer: Timer {
        interval: root.refreshInterval * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.fetchStatus();
            root.refreshMeeting();
        }
    }

    // Detect cava availability once (mirrors DMS CavaService)
    Process {
        id: cavaCheck
        command: ["sh", "-c", "command -v cava"]
        running: false
        onExited: exitCode => {
            root.cavaAvailable = exitCode === 0 && Quickshell.env("DMS_DISABLE_CAVA") !== "1";
        }
    }

    // Live microphone equalizer: run cava on the default input source only while recording
    Process {
        id: micCava
        running: root.cavaAvailable && root.showRecordingBars && root.recording
        command: ["sh", "-c", `SRC=$(pactl get-default-source 2>/dev/null)
cat > ${root._confPath} <<EOF
[general]
framerate=25
bars=6
autosens=1
[input]
method=pulse
source=$SRC
[output]
method=raw
raw_target=/dev/stdout
data_format=ascii
ascii_max_range=100
channels=mono
mono_option=average
EOF
exec cava -p ${root._confPath} < /dev/null`]

        onRunningChanged: {
            if (!running) {
                root.micValues = [0, 0, 0, 0, 0, 0];
            }
        }

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (!root.recording || data.length === 0)
                    return;
                const parts = data.split(";");
                if (parts.length >= 6) {
                    root.micValues = [parseInt(parts[0], 10), parseInt(parts[1], 10), parseInt(parts[2], 10), parseInt(parts[3], 10), parseInt(parts[4], 10), parseInt(parts[5], 10)];
                }
            }
        }
    }

    // Fallback: animate bars synthetically when cava is unavailable
    Timer {
        interval: 120
        repeat: true
        running: root.recording && root.showRecordingBars && !root.cavaAvailable
        onTriggered: {
            root.micValues = [Math.random() * 60 + 20, Math.random() * 80 + 15, Math.random() * 70 + 25, Math.random() * 80 + 15, Math.random() * 70 + 25, Math.random() * 60 + 20];
        }
    }

    Component.onCompleted: {
        cavaCheck.running = true;
        fetchStatus();
        refreshMeeting();
    }

    component StatusIcon: Item {
        width: root.meetingActive ? root.iconSize : iconText.implicitWidth
        height: root.iconSize
        implicitWidth: root.meetingActive ? root.iconSize : iconText.implicitWidth
        implicitHeight: root.iconSize

        DankIcon {
            name: "groups"
            size: root.iconSize
            color: root.meetingPaused ? Theme.warning : Theme.error
            visible: root.meetingActive
            anchors.centerIn: parent
        }

        StyledText {
            id: iconText
            text: root.statusText
            font.family: root.fontFamilyForIconTheme(root.iconTheme)
            font.pixelSize: root.iconSize
            color: Theme.widgetTextColor || Theme.surfaceText
            visible: !root.meetingActive
            anchors.centerIn: parent

            // Spin the icon while transcribing to convey processing
            RotationAnimation on rotation {
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
                running: root.statusClass === "transcribing" && root.iconIsSpinner && !root.meetingActive
                onStopped: iconText.rotation = 0
            }
        }
    }

    component RecordingBars: Row {
        height: root.barMaxH
        spacing: 2
        visible: root.recording && root.showRecordingBars

        Repeater {
            model: root.barCount
            delegate: Rectangle {
                required property int index
                width: 3
                radius: 1.5
                color: Theme.primary
                anchors.verticalCenter: parent.verticalCenter
                height: {
                    const v = Math.min(Math.max(root.micValues[index] || 0, 0), 100);
                    return root.barMinH + Math.sqrt(v / 100) * (root.barMaxH - root.barMinH);
                }
                Behavior on height {
                    NumberAnimation {
                        duration: Theme.shortDuration
                        easing.type: Theme.standardEasing
                    }
                }
            }
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            StatusIcon {
                anchors.verticalCenter: parent.verticalCenter
            }

            RecordingBars {
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: 2

            StatusIcon {
                anchors.horizontalCenter: parent.horizontalCenter
            }

            RecordingBars {
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
}
