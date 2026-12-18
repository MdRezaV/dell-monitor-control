# Changelog

All notable changes to **Dell Monitor Control** are documented in this file.

## [2.1.0] - 2026-12-18

### Added
- Configurable **Minimum contrast (%)** setting (default `25%`) matching Dell hardware limits.
- Visual restricted zone (`0%` to `minAllowed`) with a stop marker on the contrast slider.
- Hardware readout preservation: if a monitor reports a contrast value below the configured limit, the slider and label still display the true hardware value with a warning indicator.

### Changed
- Updated default presets to:
  - **Night**: `0%` brightness, `25%` contrast
  - **Low**: `0%` brightness, `50%` contrast
  - **Work**: `0%` brightness, `75%` contrast
  - **Day**: `25%` brightness, `75%` contrast
- Fixed popup auto-resizing on first launch so multiple monitors fit cleanly without clipping.

## [2.0.0] - 2026-12-18

### Added
- Sticky/snapping sliders (`StickySlider.qml`) defaulting to `5%` steps with tick marks and `−` / `+` nudge buttons.
- Quick presets bar with 4 customizable presets.
- Per-monitor input source selector (VCP `0x60`) backed by cached `ddcutil capabilities`.
- Taskbar icon scroll-wheel control and middle-click preset toggle.
- Native Plasma 6 configuration dialog (`General` and `Presets` pages).

## [1.0.0] - 2026-12-18

### Added
- Initial Plasma 6 taskbar widget for controlling brightness and contrast on Dell monitors via `ddcutil`.
- Auto-detection of connected displays, sync toggle, debounced slider updates, and sequential I2C command queue.
