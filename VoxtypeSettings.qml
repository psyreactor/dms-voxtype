import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "voxtype"

    StyledText {
        width: parent.width
        text: "Voxtype Settings"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Configure the refresh interval and icon theme for Voxtype status."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    SelectionSetting {
        settingKey: "iconTheme"
        label: "Icon Theme"
        description: "Select the icon theme to use for displaying Voxtype status."
        options: [
            {label: "Nerd Font", value: "nerd-font"},
            {label: "Emoji", value: "emoji"},
            {label: "Material", value: "material"},
            {label: "Phosphor", value: "phosphor"},
            {label: "Codicons", value: "codicons"},
            {label: "Omarchy", value: "omarchy"},
            {label: "Minimal", value: "minimal"},
            {label: "Dots", value: "dots"},
            {label: "Arrows", value: "arrows"},
            {label: "Text", value: "text"}
        ]
        defaultValue: "nerd-font"
    }

    SliderSetting {
        settingKey: "refreshInterval"
        label: "Refresh Interval"
        description: "Time interval to query Voxtype status (in seconds)."
        defaultValue: 1
        minimum: 1
        maximum: 10
        unit: "sec"
        leftIcon: "schedule"
    }

    SelectionSetting {
        settingKey: "showRecordingBars"
        label: "Recording Bars"
        description: "Show a live microphone equalizer next to the icon while recording (requires cava; falls back to a synthetic animation)."
        options: [
            {label: "Yes", value: "true"},
            {label: "No", value: "false"}
        ]
        defaultValue: "true"
    }

    SelectionSetting {
        settingKey: "hideIdleOnTimeout"
        label: "Hide Idle Icon"
        description: "Hide the icon when Voxtype has been idle for longer than the configured timeout."
        options: [
            {label: "No", value: "false"},
            {label: "Yes", value: "true"}
        ]
        defaultValue: "false"
    }

    SliderSetting {
        settingKey: "idleTimeout"
        label: "Idle Timeout"
        description: "Seconds of inactivity before hiding the idle icon."
        defaultValue: 10
        minimum: 5
        maximum: 60
        unit: "sec"
        leftIcon: "timer"
    }
}
