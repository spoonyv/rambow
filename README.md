# Rambow

A macOS menu bar app that shows how much RAM is actually available — the number Apple hides from you. I was tired of trying to figure out how close I was to paging so I asked Claude Code Opus 4.6 to create this app.

## The Problem

Activity Monitor shows "Memory Used" but never tells you how much is **free** or **available**:

![Activity Monitor hiding available RAM](rambow_problem.png)

11.29 GB "used" on a 16 GB machine sounds alarming — but gigabytes of that is reclaimable cache the system will drop instantly when apps need it. The "Memory Pressure" gauge is a vague color bar with no number. `top` isn't much better.

## What Rambow Does

Puts a stoplight in your menu bar so you know at a glance how close you are to paging:

- **Green** — Plenty Free (> 25% available, minimal swap)
- **Yellow** — Cooking with Gas (10-25% available or swap growing)
- **Red** — Paging Danger (< 10% available or heavy swap)

Click Advanced for a breakdown: Free, Reclaimable (inactive pages macOS hides), Active, Wired, Compressed, Swap Used, and Pageouts.

![Rambow in the menu bar](rambow_screenshot.png)

## Install

### Option 1: Download the .app

1. Download or clone this repo
2. Double-click `Rambow.app`
3. On first launch, macOS will block it because it's unsigned. Right-click → Open, then click Open in the dialog (or go to System Settings → Privacy & Security and click Allow)

### Option 2: Build from source

```
git clone <repo-url>
cd rambow
swift build -c release
cp .build/release/Rambow Rambow.app/Contents/MacOS/Rambow
open Rambow.app
```

To launch at login: System Settings → General → Login Items → add Rambow.

## How It Works

Rambow reads memory stats directly from the Mach kernel API (`host_statistics64`) every 3 seconds (~0.2% CPU) and displays within the app:

```
Available = (free + inactive pages) × page size
```

This is the memory macOS can hand to apps without swapping to disk — the number that actually matters.

## Requirements

- macOS 13 (Ventura) or later
- Apple Silicon or Intel
- Built on macOS 15 Sequoia; not yet tested on macOS 26 Tahoe
