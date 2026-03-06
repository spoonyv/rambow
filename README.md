# Rambow

A macOS menu bar app that shows how much RAM is actually available — the number Apple hides from you.

## The Problem

Activity Monitor shows "Memory Used" but never tells you how much is **free** or **available**:

![Activity Monitor hiding available RAM](rambow_problem.png)

11.29 GB "used" on a 16 GB machine sounds alarming — but gigabytes of that is reclaimable cache the system will drop instantly when apps need it. The "Memory Pressure" gauge is a vague color bar with no number. `top` isn't much better.

## What Rambow Does

Puts a stoplight in your menu bar so you know at a glance how close you are to paging:

- **Green** — Plenty Free (> 25% available, minimal swap)
- **Yellow** — Cooking with Gas (10-25% available or swap growing)
- **Red** — Paging Danger (< 10% available or heavy swap)

Click it for a breakdown: Free, Reclaimable (inactive pages macOS hides), Active, Wired, Compressed, Swap Used, and Pageouts.

## Install

```
git clone <repo-url>
cd rambow
swift build -c release
cp .build/release/Rambow Rambow.app/Contents/MacOS/Rambow
open Rambow.app
```

To launch at login: System Settings → General → Login Items → add Rambow.

## How It Works

Rambow reads memory stats directly from the Mach kernel API (`host_statistics64`) every 3 seconds (~0.2% CPU) and computes:

```
Available = (free + inactive pages) × page size
```

This is the memory macOS can hand to apps without swapping to disk — the number that actually matters.

## Requirements

- macOS 13 (Ventura) or later
- Apple Silicon or Intel
