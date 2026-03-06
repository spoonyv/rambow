# Rambow

A macOS memory app that answers the one question Apple won't: **how much RAM is actually available?**

## The Problem

Apple's Activity Monitor deliberately obscures available memory. See `rambow_problem.png` — a 16 GB Mac showing:

| Metric | Value |
|---|---|
| Physical Memory | 16.00 GB |
| Memory Used | 11.29 GB |
| Cached Files | 4.79 GB |
| App Memory | 8.57 GB |
| Wired Memory | 1.62 GB |
| Compressed | 219.6 MB |

Nowhere does it say **free** or **available**. A user sees "11.29 GB used" on a 16 GB machine and panics — but that number is misleading because it lumps in gigabytes of reclaimable cache and compressed pages. The "Memory Pressure" gauge is a vague green/yellow/red bar with no number. `top` isn't much better.

The result: users think they need more RAM when they actually have plenty available. Or they have no idea when they're truly running low.

### Why "Memory Used" lies

macOS categorizes physical RAM into these buckets (accessible via `vm_stat` / Mach `host_statistics64` API):

- **Free** — not in use at all
- **Active** — in use and recently referenced by apps
- **Inactive** — was in use but hasn't been touched recently; **reclaimable on demand**
- **Speculative** — pre-fetched from disk; **reclaimable on demand**
- **Wired** — locked by the kernel; cannot be paged out or reclaimed
- **Compressed** — squeezed into less RAM by the compressor (subset of active/inactive)
- **Purgeable** — marked as discardable by the app that owns it; **reclaimable on demand**
- **File-backed / Cached** — disk cache sitting in RAM; **reclaimable on demand**

Activity Monitor's "Memory Used" includes inactive, cached, and compressed pages that the system **will happily reclaim** the instant an app needs them. It conflates "occupied" with "committed," making usage look far worse than it is.

### What "available" actually means

Available RAM = everything the system can hand to a new app without resorting to swap:

```
Available = Free + Inactive + Purgeable + (File-backed cache)
```

This is the number users actually care about, and Apple hides it.

For reference, `memory_pressure` (CLI) reports a "System-wide memory free percentage" that gets close, and psutil uses `(free + inactive) * page_size` as its approximation. Neither is surfaced in any standard macOS GUI.

## Architecture

Swift + AppKit menu bar app. No dock icon, no window — lives entirely in the menu bar.

### Primary use case

**Avoiding the paging cliff.** The stoplight tells you how close you are to running out of available RAM. Swap usage is shown for reference but does not affect the stoplight — macOS accumulates swap proactively even when RAM is plentiful, so swap alone is not a reliable danger signal.

- **Green** — Plenty Free. Available > 25% of physical RAM
- **Yellow** — Cooking with Gas. Available 15-25%
- **Red** — Paging Danger. Available < 15%

### What it shows

**Menu bar**: colored stoplight dot + "X.X GB" available

**Dropdown menu** (click to open):
- `X.X GB of 16.0 GB Available`
- Status label (colored: "Plenty Free" / "Cooking with Gas" / "Paging Danger")
- Breakdown: Free, Reclaimable (inactive), Active, Wired, Compressed
- Swap Used + Pageouts (lifetime count since boot)
- Quit

### Data source

- Mach API `host_statistics64()` with `HOST_VM_INFO64` → `vm_statistics64_data_t`
- `sysctlbyname("hw.memsize")` for total physical RAM
- `sysctlbyname("vm.swapusage")` for swap
- `vm_page_size` for page size (16 KB on Apple Silicon, 4 KB on Intel)
- Available = `(free_count + inactive_count) * page_size`
- Poll interval: 3 seconds

### Building and running

```
# Debug
swift build
.build/debug/Rambow

# Release .app bundle
swift build -c release
cp .build/release/Rambow Rambow.app/Contents/MacOS/Rambow
open Rambow.app
```

The .app bundle has `LSUIElement = true` in its Info.plist so it runs as a menu-bar-only app (no dock icon). To launch at login: System Settings → General → Login Items → add Rambow.

### File layout

```
Package.swift
Sources/Rambow/
  main.swift            — AppDelegate, NSStatusItem, menu, entry point
  MemoryMonitor.swift   — MemoryStats struct, Mach API fetch, status thresholds
Rambow.app/
  Contents/
    Info.plist          — LSUIElement, bundle ID, version
    MacOS/Rambow        — release binary
    Resources/
```

### Stretch goals

- History sparkline of available RAM over the last N minutes
- Per-app breakdown: top memory consumers
- Threshold alerts: notification when available drops below user-set GB value
- "What if I quit X?" estimate

## Key references

- `vm_stat` man page and Mach `host_statistics64` API
- Apple's [Viewing Virtual Memory Usage](https://developer.apple.com/library/archive/documentation/Performance/Conceptual/ManagingMemory/Articles/VMPages.html) docs
- [psutil issue #1277](https://github.com/giampaolo/psutil/issues/1277) — discussion of macOS available memory accuracy
- [nickdowell/vm_info](https://github.com/nickdowell/vm_info) — reference implementation that mirrors Activity Monitor's math
- [newosxbook.com — Memory Pressure internals](https://newosxbook.com/articles/MemoryPressure.html)
