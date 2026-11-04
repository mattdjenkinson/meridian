# Meridian

A small macOS 27 menu bar app for keeping an eye on other time zones.

- Shows any number of clocks in the menu bar (as `NYC 09:32`, `New York 09:32` or just `09:32`).
- Click it for a clean list of your clocks on Liquid Glass, with a glass toolbar and a
  "plan ahead" slider that shifts all times ±12 hours.
- Add cities from the popover (⌘N) or Settings (⌘,). Rename them, set the short
  code, toggle them in the menu bar, and drag to reorder.
- Liquid Glass app icon in `Resources/Meridian.icon` (open it in Icon Composer to tweak).
- 12/24-hour, seconds, launch at login, and eight accent colours from 2026–27
  colour forecasts (Luminous Blue, WGSN × Coloro Colour of the Year 2027, by default).

## Build

Requires Xcode 27 on macOS 27.

```bash
./scripts/build.sh --run
```

This builds `build/Meridian.app` (ad-hoc signed) and launches it. Copy it to
`/Applications` if you want "Open at login" to stick. You can also open
`Package.swift` in Xcode to edit and debug.
