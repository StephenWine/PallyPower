# PallyPower

Designed for WoW 1.12 and 1.14 servers with cross-faction support enabled.

**Main assignment UI frame:**

<img width="698" height="199" alt="Main assignment UI" src="https://github.com/user-attachments/assets/d1fe62c3-5679-45d7-86e6-a8149b18d1cf" />

**BuffBar:**

<img width="130" height="318" alt="BuffBar" src="https://github.com/user-attachments/assets/d7a99986-6d31-4caa-9184-897c08dc520d" />

## Installation

1. Click the green **Code** button above and select **Download ZIP**.
2. Extract the zip file.
3. Rename the folder from `PallyPower-1.12-main` to `PallyPower` (remove `-1.12-main`!).
4. Move it into your `Interface\AddOns\` folder.

## Slash Commands

| Command | Description |
| :--- | :--- |
| `/pp` or `/pallypower` | Toggle the main assignment UI frame |
| `/pp report` | Print current blessing/aura assignments to raid or party chat |
| `/pp debug` | Toggle debug mode (prints diagnostic info to chat) |
| `/pp ver` | Version check |

## Features

-  Dual-Client Compatibility (1.12 & 1.14): Split into dedicated client modules (PallyPower_112.lua and PallyPower_114.lua) with seamless cross-client synchronization across parties, raids, battlegrounds, and separate instances.
-  Shaman Class Support: Added for cross-faction compatibility, including full UI grid columns and localization.
-  Persistent Buff Timers: Active blessing timers remain visible even after disconnecting or reloading the UI.
-  Reagent Tracking & Instant Sync: Displays remaining Symbol of Kings counts for all Paladins in the group and immediately syncs assignments across zones and battlegrounds.
-  Smart Rebuffing on GCD: Out-of-range players are no longer falsely marked as buffed, allowing you to quickly rebuff players who missed the initial cast.
-  Clear Talent Display: Improved talent formatting alongside blessing icons (e.g., +5).
-  Party & Reagent-Free Buffing: Automatically falls back to single-target blessings when out of Symbol of Kings (or before learning Greater Blessings), and allows right-clicking any buff button to cast lesser blessings across your party, raid, or battleground.
