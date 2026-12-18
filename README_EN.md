# PvP Compass

PvP addon for **every class** on **WoW Forever** (Warrior, Paladin, Hunter, Rogue, Priest, Shaman, Mage, Warlock and Feral Druid): shows the next action, warns about nearby enemies, and tracks PvP and battleground history.

## Features

- Action panel with the next spell, keybind, cooldown, combo points, and visual state.
- Nearby enemy player list based on nameplates, with optional on-screen alerts when an enemy appears (class icon and color, full name, level and guild) or targets you ("TARGETING YOU" plus who it is).
- Enemy role: a tank, healer or DPS icon above each enemy player's nameplate and in the nearby list, so you know whom to attack first. Healers get a large icon with a green glow. A guess from the class is dimmed and marked "?"; it becomes certain once a talent clue is seen (for example Shadowform or Nature's Swiftness). Roles are remembered for 60 days; turn it off in Settings > Enemies. Choose its position (above the name, left or right of the health bar) on a sample nameplate in Settings > Enemies, and fine-tune it by dragging the icon or with the Position X and Position Y sliders.
- Low-health potion alert: "Use your Health Potion!" with a health potion icon on each side and your health percentage below. It takes priority over enemy alerts; set the threshold in Settings > Potion.
- Optional guild announcement of each win with your full name and level, e.g. `Uiss Sorry (level 38) killed Usoo Lala (Hunter, level 34)`.
- Guild PvP ranking: top-5 podium and a table with Total, World, BG, each battleground, Deaths, K/D and win %, for all time, this month or this week, with a class filter. Data is shared automatically with guild members who use the addon and relayed between them, so everyone shows up even when offline. Only PvP Compass users are listed.
- Combat history with sortable opponent records.
- Battleground summary and records by battleground.
- Green win and red loss skulls on the world map.
- Minimap button and a settings window with the native WoW look, organized by category (General, Action panel, Enemies, Potion, Map, History and Spells), in Spanish or English. Hover an option to see what it does. The General page has buttons to open the history, unlock or lock the panels (action panel, enemy list and alerts) and reset their positions.

## Installation

1. Close the game.
2. Extract the `PvPCompass` folder into:
   `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns`
3. Start the game and type `/pvpc`.

## Commands

| Command | Action |
|---|---|
| `/pvpc` | Open settings |
| `/pvpc en` | Switch to English |
| `/pvpc es` | Switch to Spanish |
| `/pvpc unlock` / `/pvpc lock` | Move or lock panels |
| `/pvpc icon` | Show or hide the action panel |
| `/pvpc history` | Open fight history |
| `/pvpc bg` | Open battleground history |
| `/pvpc ranking` | Open the guild PvP ranking (also Alt + click on the minimap button) |
| `/pvpc mark` | Test skull marking on your target |
| `/pvpc potion` | Show the potion alert to check it is visible |
| `/pvpc roles` | *(temporary)* For 2 minutes, checks which enemy data the game exposes (to improve role detection in battlegrounds) |
| `/pvpc reset` | Reset positions |
| `/pvpc rolestest` | *(temporary)* For 60 s, shows the role icon on every nameplate, NPCs included, to check that it is visible |
| `/pvpc debug` | Diagnostic information |
