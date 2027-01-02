# PvP Arsenal

PvP Arsenal is a battleground and world PvP addon for **World of Warcraft Forever 1.60.1**. See which bases are about to flip, call for help and spot enemies targeting you. Open the dashboard with `/pvpa` to review matches, track your rank and plan your next gear upgrade.

**[Download PvPArsenal.zip](https://github.com/PatrickGutorski/PG-PvP-Arsenal/releases/latest/download/PvPArsenal.zip)** · [Install](#install) · [Full guide](GUIDE.md) · [Changelog](CHANGELOG.md)

[Battle HUD](#in-battle) · [Team calls](#team-calls-and-rosters) · [World PvP](#world-pvp) · [Dashboard](#dashboard) · [Match history](#match-history) · [Gear](#gear-overview) · [HUD setup](#hud-setup)

![PvP Arsenal overview with the Battle HUD, callout wheel, Battle Alerts, Threat Tracker and session dashboard](previews/PvP-Arsenal-Overview.png)

## In battle

Expand the screenshot sections below for examples from live matches and in-game HUD previews.

Switch between **Small**, **Score** and **Objectives** on the Battle HUD. Each battleground remembers its own view. Follow your honor and reputation gains while you play, then check your kills, deaths, damage and healing at the end of the match.

| Battleground | What the HUD tracks |
| --- | --- |
| **Arathi Basin** | Five bases, capture timers, the projected finish and how many bases you need to hold. |
| **Alterac Valley** | Surviving towers and bunkers, graveyard control and assault timers. |
| **Warsong Gulch** | Captures, flag pickups, drops and estimated flag returns. |
| **Darkspear Islands** | Four bases, the center flag and a forecast based on the current scoring pace. |

<details>
<summary>See the objective HUD for all four battlegrounds</summary>

| Arathi Basin | Alterac Valley |
| --- | --- |
| ![Arathi Basin forecast and Lumber Mill capture timer](previews/screenshots/Arathi-Basin.png) | ![Alterac Valley towers, bunkers and graveyards by faction](previews/screenshots/Alterac-Valley.png) |
| **Warsong Gulch** | **Darkspear Islands** |
| ![Warsong Gulch capture score and flag states](previews/screenshots/Warsong-Gulch.png) | ![Darkspear Islands base timers and center flag](previews/screenshots/Darkspear-Islands.png) |

</details>

<details>
<summary>See Small, Score and the end-of-match summary</summary>

![Small HUD with score, time, honor and reputation](previews/screenshots/Small.png)

![Score view with faction totals, base ownership and estimated finish](previews/screenshots/Score.png)

![Match result, duration, personal stats and rewards](previews/screenshots/Results.png)

</details>

## Team calls and rosters

- **Callout wheel** — Click an objective and choose an enemy count or **Clear**. In Warsong Gulch, call out a flag carrier’s route. Click a chat bubble to share a timer or forecast when WoW allows it.
- **Battle Alerts** — Follow player calls, captures, assaults and flag changes in one feed. Mute sounds without hiding messages. Before the gates open, you can check for missing team buffs and post a reminder.
- **Team composition** — Click the crossed swords to compare player counts, classes and average ranks. Select a class to filter both rosters or group players by rank.

<details>
<summary>See Battle Alerts, team composition and the full roster</summary>

![Battle Alerts showing incoming enemies, an attack and an all clear](previews/screenshots/Battle-Alerts.png)

![Alliance and Horde class counts and average ranks](previews/screenshots/Team-Composition.png)

![Both teams grouped by class with individual ranks](previews/screenshots/Roster.png)

</details>

## World PvP

**Threat Tracker** highlights nearby enemies targeting you and can warn you about stealth. Select an identified opponent to target them, check their health or send a ping. Right-click a player to mark them as a **Rival** or add another **Kill on Sight** reason.

Open **World PvP → Encounters** to review up to 500 outdoor encounters per character. Search by name or open **Rivals** to see your history with a familiar opponent, including confirmed victories and deaths.

<details>
<summary>See Threat Tracker and the selected target</summary>

![Threat Tracker highlighting the warrior targeting you](previews/screenshots/Threat-Tracker.png)

![Selected enemy’s level, class and remaining health](previews/screenshots/Target.png)

</details>

## Dashboard

Type `/pvpa` or click the minimap helmet to open the dashboard. **Now** shows queue times while you wait, live stats and objectives in battle, and session highlights afterward. Select a highlight to open its match report. In a capital, check which gear you can buy.

![The live Now dashboard with personal stats, contested objectives and team composition in Alterac Valley](previews/screenshots/Now-Live.png)

- **Session and rank** — Track honor and rank points per hour, check your next rank goal and revisit personal bests. Select your portrait to browse another character’s saved progress.
- **Battlegrounds** — Compare win rates, reputation, marks and hourly rewards. Switch between battle time alone and time including queues to see how waiting affects your hourly rates.
- **Weekly quests** — Check Field of Honor objectives, completion and rank point rewards. Choose **Show quest giver** to find Wizzik Dustfizz on the Tanaris map.

<details>
<summary>See the session recap and weekly quests</summary>

![Session recap with highlights, reputation progress and recent matches](previews/screenshots/Session-Recap.png)

![Weekly PvP quests with objectives, rewards and completion status](previews/screenshots/Weekly-Quests.png)

</details>

<details>
<summary>Compare battlegrounds and inspect a single map</summary>

![All four battlegrounds with results, queue times and reward rates](previews/screenshots/Battlegrounds.png)

![Darkspear Islands reputation, match results and performance](previews/screenshots/Map-Details.png)

</details>

## Match history

Search **Library** by battleground, date, result or battle ID. Bookmark a close game, filter the scoreboard by team, review key events in the **Timeline** or check the **Equipment** you wore at entry.

PvP Arsenal keeps up to 2,000 matches per character and the latest 100 rosters. Use `/pvpa export` to copy personal match data as CSV. Rosters stay local.

<details>
<summary>See the match library and scoreboard</summary>

![Match library with search, filters, bookmarks and CSV export](previews/screenshots/Library.png)

![Darkspear Islands scoreboard with player stats and match rewards](previews/screenshots/Scoreboard.png)

</details>

<details>
<summary>Review the event timeline and equipped gear</summary>

![Timeline of recorded battleground announcements](previews/screenshots/Timeline.png)

![Equipment worn at the start of a Darkspear Islands match](previews/screenshots/Equipment.png)

</details>

## Gear overview

Open **Rewards** with `/pvpa gear` to browse rank gear, honor rewards, epic sets and faction rewards. Filter by class, specialization or equipment slot to find upgrades. Red numbers show how much honor and how many marks you still need.

![Epic sets in PvP Arsenal showing owned pieces, item level upgrades, honor costs and missing battleground marks](previews/PvP-Arsenal-Epic-Sets.png)

Click `+` beside an item to add it to your **Wishlist**. The wishlist adds up known costs and flags any rank, level or reputation requirements you haven’t met.

In bags and vendor lists, a gold star marks wishlist items. A specialization icon identifies gear made for a particular spec.

<details>
<summary>See rank rewards and filter tips</summary>

On the **Rank** tab, select one or more ranks to compare rewards. Use **Affordable** to see what your current balances cover and **Unlocked** to check rank, level and reputation requirements.

![Rank rewards in PvP Arsenal showing rank and slot filters, item costs and wishlist buttons](previews/PvP-Arsenal-Rank-Rewards.png)

</details>

## HUD setup

Outside combat, hold **Alt** and drag a panel with the left mouse button to reposition it. Use `/pvpa edit` to preview different maps and match states, resize panels, snap them to a grid or attach them to one another.

Choose where each panel appears in **Settings**. Scale the dashboard separately, adjust alert sounds or right-click the minimap helmet to hide and restore the panels.

<details>
<summary>See the HUD editor, panel attachment and settings</summary>

| Battle HUD | Attached Battle Alerts |
| --- | --- |
| ![Edit HUD with scale, position and width controls](previews/screenshots/Edit-HUD.png) | ![Battle Alerts attachment and spacing controls](previews/screenshots/Attachment.png) |

![Dashboard settings with panel options and a separate scale slider](previews/screenshots/Settings.png)

</details>

## Install

1. Download [PvPArsenal.zip](https://github.com/PatrickGutorski/PG-PvP-Arsenal/releases/latest/download/PvPArsenal.zip) and extract it.
2. Copy the entire `PGPvPArsenal` folder, including `Media` and `StudioDark`, into your client’s `Interface/AddOns` folder.
3. Restart WoW and enable **PvP Arsenal** at character selection.
4. On first login, complete the [HUD tutorial](GUIDE.md#first-login) to unlock the addon.

<details>
<summary>See the first-login tutorial</summary>

Practice calls, targeting and pings without sending messages or changing your live target. Replay the tutorial anytime with `/pvpa tutorial`.

![In-game tutorial showing a practice target and the Threat Tracker](previews/screenshots/Tutorial.png)

</details>

Use `/pvpa minimap` to restore the helmet icon and `/pvpa settings` to open Settings.

[All commands](GUIDE.md#slash-commands) · [Installation help](INSTALL.md) · [Full guide](GUIDE.md) · [Changelog](CHANGELOG.md)
