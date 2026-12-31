# Forever PvP

PvP companion for **World of Warcraft Forever 1.60.1**.

- Battleground HUD, objectives, and team callouts
- Honor, rank progress, and match history
- PvP gear catalog and rewards
- World PvP encounters, nearby enemies, and Kill on Sight list

## Install

- Download [the current source](https://github.com/PatrickGutorski/WoWForeverPvPAddon/archive/refs/heads/main.zip) for the bundled Studio Dark interface.
- Extract it and copy the entire **ForeverPvP** folder, including **StudioDark**, into your client’s **Interface/AddOns** folder.
- Restart WoW and enable **Forever PvP** at character selection.
- Click the helmet minimap icon to open it. Missing icon? Use `/fpvp minimap`.

Updating? Replace the addon folder and keep your **WTF** folder to preserve saved data.

## Interface designs

**Studio Dark** opens by default on a fresh install. Updates preserve your [interface choice](INSTALL.md#interface-designs). Type `/fpvp ui` to list the commands for switching outside combat. Both interfaces share match history, calculations, settings and live event handlers.

| Design | How to explore | Previews |
|---|---|---|
| **Original** | Open the classic overview, match history and battleground HUD with `/fpvp ui original`. | [Overview](previews/Dashboard-overview.png) · [History](previews/Dashboard-history.png) |
| **Studio Dark** | Follow your current activity, filter the match library and bookmark reports with `/fpvp ui studiodark`. Studio Dark uses Original’s fonts, battle HUD, alerts and threat tracker. | [Now](previews/Design-StudioDark.png) · [Live battle](previews/Design-StudioDark-live.png) · [Library](previews/Design-StudioDark-history.png) · [Battle HUD](previews/Design-StudioDark-HUD.png) |

These previews use sample data rendered by the addon with approximate fonts and icons.

[Installation help](INSTALL.md) · [Full guide](GUIDE.md) · [Changelog](CHANGELOG.md)
