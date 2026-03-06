# Updates

## v0.2 — 2026-03-06

- Stoplight now based purely on available RAM percentage — swap no longer affects color
- Red threshold raised from 10% to 15% for earlier warning
- macOS accumulates swap proactively even with plenty of RAM, so swap was causing false yellows/reds
- Added pre-built .app install option to README
- Added screenshot to README

## v0.1 — 2026-03-06

- Initial release
- Menu bar stoplight: green/yellow/red based on available RAM and swap
- Dropdown showing available GB, status label, formula, advanced breakdown
- 3-second polling via Mach kernel API
