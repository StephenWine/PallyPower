# PallyPower

Made for WoW version 1.12 servers with cross-faction enabled.

Main assignment UI frame:

![Main assignment UI](első_kép_linkje)

BuffBar:

![BuffBar](második_kép_linkje)

## Installation

1. Click the green **Code** button above and select **Download ZIP**.
2. Extract the zip file.
3. Rename the folder from `PallyPower-1.12-main` to `PallyPower` (remove `-1.12-main`!).
4. Move it into your `Interface\AddOns\` folder.

## Slash Commands

| Command | Description |
| /pp or /pallypower | Toggle the main assignment UI frame |
| /pp report | Print current blessing/aura assignments to raid or party chat |
| /pp debug | Toggle debug mode (prints diagnostic info to chat) |

## Features

- **Shaman class:** Added for cross-faction compatibility (including full UI grid and localization support).
- **Buff timers:** Remain visible after disconnecting or reloading the UI.
- **Blessing spam on GCD:** Fixed an issue where players out of range were incorrectly marked as buffed, preventing them from receiving the blessing again through the addon. You can now correctly rebuff players who missed the initial cast.
- **Talent display:** Improved talent formatting for better clarity, displayed as Blessing (+Talent) (e.g. Blessing icon (+5)).
- **Battleground & Raid support:** Instant roster scanning when entering battlegrounds or raids, ensuring the buff bar appears immediately without scan delays.
