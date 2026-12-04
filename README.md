# PallyPower

Made for WoW version 1.12 and 1.14 servers with cross-faction enabled.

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

## Features

- **Shaman class:** Added for cross-faction compatibility (including full UI grid and localization support).
- **Buff timers:** Remain visible after disconnecting or reloading the UI.
- **Blessing spam on GCD:** Fixed an issue where players out of range were incorrectly marked as buffed, preventing them from receiving the blessing again through the addon. You can now correctly rebuff players who missed the initial cast.
- **Talent display:** Improved talent formatting for better clarity, displayed as Blessing (+Talent) (e.g. Blessing icon (+5)).
- **Battleground & Raid support:** Instant roster scanning when entering battlegrounds or raids, ensuring the buff bar appears immediately without scan delays.
- **Party & reagent-free buffing:** Automatically falls back to 5-minute single-target blessings when out of Symbol of Kings (or before learning Greater Blessings), and allows right-clicking any buff button to cast lesser blessings on your own party/subgroup.
