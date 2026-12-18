# Dell Monitor Control (KDE Plasma 6 Widget)

A native KDE Plasma 6 taskbar widget for controlling external Dell monitors (and any DDC/CI-compatible display) via [`ddcutil`](https://www.ddcutil.com/).

## Features

- **Auto-detection & multi-monitor support**: Detects all connected DDC/CI monitors (tested on `DELL U2518D` and `DELL SE2419H`) and dynamically resizes the popup to fit them.
- **Sticky / snapping sliders**: Defaults to **5%** steps (`SnapAlways`) with visual tick marks (`0 / 25 / 50 / 75 / 100`) and `−` / `+` nudge buttons so landing on values like `75`, `70`, or `65` is effortless. Step size is configurable (`1%`, `5%`, or `10%`).
- **Hardware minimum contrast protection**: Dell monitors often reject low contrast values (e.g. `< 25%`) with `DDCRC_VERIFY`. The slider shows a tinted restricted zone from `0%` to the configured minimum (default **`25%`**) and prevents sending values below it — while still accurately displaying the true hardware value in warning color if the monitor ever reports something lower.
- **Quick presets bar** (customizable in Settings):

  | Preset | Brightness | Contrast |
  | --- | --- | --- |
  | **Night** | `0%` | `25%` |
  | **Low** | `0%` | `50%` |
  | **Work** | `0%` | `75%` |
  | **Day** | `25%` | `75%` |

- **Per-monitor input source switching** (VCP `0x60`): Reads each monitor's supported inputs from `ddcutil capabilities` and caches them in `~/.cache/dell-monitor-control/`.
- **Taskbar icon shortcuts**:
  - **Left-click**: open/close popup.
  - **Scroll wheel**: adjust brightness or contrast across all monitors by the snap step (configurable or disabled).
  - **Middle-click**: toggle between Preset 1 (`Night`) and Preset 4 (`Day`).
- **Sync toggle**: Link or unlink sliders to adjust all monitors together or independently.
- **I2C-safe command queue**: Debounces slider drags (180 ms) and executes `ddcutil` calls sequentially to avoid bus collisions.
- **Native KDE theming**: Built with `PlasmaComponents3` and `Kirigami`.

## Prerequisites

- **KDE Plasma 6** (`kpackagetool6`, `org.kde.plasma.plasma5support`)
- **`ddcutil`** installed and working for your user (typically in the `i2c` group with the `i2c-dev` kernel module loaded)
- `bash` and `awk`

Verify `ddcutil` works without `sudo`:

```bash
ddcutil detect
```

## Installation

### Quick install / upgrade

```bash
git clone https://github.com/MdRezaV/dell-monitor-control.git
cd dell-monitor-control
./install.sh
```

Then add the widget to your panel:

1. Right-click your KDE panel → **Add or Manage Widgets…**
2. Search for **Dell Monitor Control**
3. Drag it onto your taskbar.

After upgrading an already-loaded widget, reload Plasma Shell so it picks up the new QML files:

```bash
kquitapp6 plasmashell && kstart plasmashell
```

### Uninstall

```bash
./install.sh --uninstall
```

### Manual install

```bash
kpackagetool6 --type Plasma/Applet --install .
```

## Configuration

Right-click the taskbar icon → **Configure Dell Monitor Control…** (or click the gear icon in the popup header):

- **General**: slider snap step (`1%` / `5%` / `10%`), minimum contrast limit (default `25%`), panel scroll wheel action, default sync state, and visibility toggles for presets, input selector, tick marks, and `−` / `+` buttons.
- **Presets**: edit the name, brightness, and contrast of all 4 quick presets.

## Helper script

`contents/code/helper.sh` handles all `ddcutil` communication and can be tested directly:

```bash
# List detected displays with brightness, contrast, current input, and supported inputs
./contents/code/helper.sh detect

# Set brightness, contrast, and/or input (use '-' to skip a field)
./contents/code/helper.sh set 1 25 75 -

# Clear cached input capability files
./contents/code/helper.sh clear-cache
```

## Troubleshooting

- **`DDCRC_VERIFY` on contrast**: Some Dell monitors refuse contrast values below `25%`. Adjust **Minimum contrast (%)** in Settings to match your monitor's lowest accepted value.
- **No monitors detected**: Make sure `ddcutil detect` works in a terminal without `sudo`, DDC/CI is enabled in your monitor's OSD menu, and your user has permission to access `/dev/i2c-*`.
- **Stale input list after swapping cables**: Run `./contents/code/helper.sh clear-cache` and click Refresh in the widget.

## License

This project is licensed under the [GNU General Public License v2.0 or later](LICENSE).
