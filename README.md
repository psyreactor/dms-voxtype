# Voxtype Plugin for DMS

A simple widget that displays the current Voxtype status icon/text in the DMS bar, updating periodically.

![Screenshot](./screenshot.png)

## Features

- **Status polling** using `voxtype status --format json`
- **Native vector icons** using DMS `DankIcon` (aligned with official Material style).
- **Interactive Mouse Actions**:
  - **Left-click**: Toggles recording (`voxtype record toggle`).
  - **Right-click**: Restarts the systemd user service (`systemctl --user restart voxtype`).
- **Visual Feedback**: The microphone icon pulses with a smooth opacity animation when recording.
- **Configurable refresh interval** (in seconds)
- **Configurable icon theme**

## Prerequisites & Installation

### 1. Install Voxtype on Arch Linux

You can install `voxtype` from the AUR using an AUR helper like `paru` or `yay`:

```bash
paru -S voxtype-bin
```

Download the recommended multilingual transcription model (e.g. `large-v3-turbo`):

```bash
voxtype setup --download --model large-v3-turbo
```

### 2. Configure GPU Acceleration (Recommended for Vulkan/AMD)

To enable GPU acceleration (using Vulkan on AMD/Intel/Nvidia cards):

```bash
sudo voxtype setup gpu --enable
```

Verify your GPU configuration:

```bash
voxtype setup gpu
```

### 3. Voxtype Configuration

Configure your preferences in `~/.config/voxtype/config.toml`. Here is a recommended configuration for high-performance local transcription with multilingual support (`es` and `en`) and Silero VAD filtering:

```toml
# ~/.config/voxtype/config.toml
engine = "whisper"
backend = "local"
on_demand_loading = false
gpu_isolation = false

[whisper]
model = "large-v3-turbo"
language = ["es", "en"]
prompt = "DMS, Niri, Logseq, CachyOS, Arch Linux"

[input]
# Turn off evdev hotkey if you use a compositor keybind instead
hotkey = false
silence_threshold = 0.5
silence_min_ms = 100

[output]
mode = "type"

[output.post_process]
# Copies transcription to the clipboard while keeping keyboard typing active
command = "tee >(wl-copy) | cat"
timeout_ms = 5000
```

Start and enable the user-level systemd service:

```bash
systemctl --user enable --now voxtype.service
```

Ensure everything checks out:

```bash
voxtype setup check
```

### 4. Enable the DMS Plugin

Once Voxtype is running:

1. Open DMS Settings (<kbd>Super + ,</kbd>).
2. Go to the **Plugins** tab.
3. Enable the **Voxtype** plugin.
4. Add the `voxtype` widget to your DankBar layout in `~/.config/DankMaterialShell/settings.json`.

## Usage

The widget periodically runs `voxtype status --format json --icon-theme <iconTheme>` and shows the `text` field from the JSON response directly in the bar, using the font that matches the selected icon theme.

## Settings

- **Icon Theme**
  - Key: `iconTheme`
  - Description: Select the icon theme to use for displaying Voxtype status.
  - Options:
    - `nerd-font` (default)
    - `emoji`
    - `material`
    - `phosphor`
    - `codicons`
    - `omarchy`
    - `minimal`
    - `dots`
    - `arrows`
    - `text`

- **Refresh Interval**
  - Key: `refreshInterval`
  - Description: Time interval to query Voxtype status (in seconds).
  - Default: `1`
  - Range: `1`–`10`

## Files

- `plugin.json` - Plugin manifest and metadata
- `VoxtypeWidget.qml` - Main widget component
- `VoxtypeSettings.qml` - Settings UI
- `README.md` - This file

## Permissions

This plugin requires:
- `process` - To execute and monitor the `voxtype` command

## Command

The widget uses the following command to query status (values simplified):

```bash
voxtype status --format json --icon-theme <iconTheme>
```

Example output from Voxtype:

```json
{
  "text": "🎙️",
  "alt": "idle",
  "class": "idle",
  "tooltip": "Voxtype ready - hold hotkey to record"
}
```
