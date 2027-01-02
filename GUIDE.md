# PvP Arsenal 0.3.144

For World of Warcraft Forever 1.60.1. The addon appears as **PvP Arsenal** in game.

## Installation

1. Download [PvPArsenal.zip](https://github.com/PatrickGutorski/PG-PvP-Arsenal/releases/latest/download/PvPArsenal.zip) and extract it.
2. Copy the **PGPvPArsenal** folder into your World of Warcraft Forever client's **Interface/AddOns** folder.
3. Check that the addon manifest is at `Interface/AddOns/PGPvPArsenal/PGPvPArsenal.toc`. Avoid an extra nested project or `PGPvPArsenal` folder.
4. Start or restart the client. At character selection, open **AddOns** and enable **PvP Arsenal**.
5. Log in and complete the HUD tutorial on a fresh install. Click the helmet minimap icon to open the journal. If the icon is hidden, enter `/pvpa minimap` to restore it.

Keep all files inside the addon folder, including `Media` and `StudioDark`. For later updates, replace `PGPvPArsenal` with the latest folder and keep your client's **WTF** folder. See [installation help](INSTALL.md) and the [changelog](CHANGELOG.md).

### Interface language

PvP Arsenal follows your WoW client language by default. Open **Settings → Language** at the top of any Settings page to switch immediately. The choice applies to all characters on the account. Choose **Game language** to follow the client again.

The interface supports English, German, Spanish (shared by both Spanish regions), French, Italian, Brazilian Portuguese, Russian, Korean, Simplified Chinese and Traditional Chinese. Unknown languages and missing translations fall back to English.

The setting affects addon menus, tooltips and alerts. Team callouts, score announcements, buff requests and their chat drafts stay in English. WoW supplies its own item and spell tooltips in the client language.

### Update notices

When you log in or join a party, raid, battleground or guild, PvP Arsenal exchanges version numbers through WoW’s hidden addon messages. If two different characters report the same newer version during one session, you get a private chat notice. The addon remembers the highest version announced across characters and reloads. It saves no player names for this check.

Only copies with version checking can participate. You may miss a release if WoW restricts addon messages or you haven’t encountered enough players using it. Update through CurseForge or [GitHub](https://github.com/PatrickGutorski/PG-PvP-Arsenal/releases/latest).

## First login

On a fresh install, complete ten steps in a practice Arathi Basin match to unlock PvP Arsenal. Follow the red border to find each control. Switch to Score, share the forecast, open Objectives and report the Lumber Mill timer.

Left-click **Stables** to open the callout wheel. Press **3** or click **3** to warn your team about three incoming enemies. For the Clear step, open the Stables wheel again and **press C**. If **Mouse-only wheel** is on or keyboard shortcuts are unavailable, click **Clear** instead. Practice keeps your live wheel settings.

In step seven, **Battle Alerts** lists the newest team call first. Each timer shows when that call expires. Click the bell once to mute practice pings. A red X appears on the bell, the calls stay visible and practice advances automatically. Your live sound settings stay the same.

In step eight, click the crossed swords in the HUD header to open **Team composition**. Compare player counts, average ranks and classes, then close the sample window using the X with the red border.

In step nine, **Threat Tracker** shows three nearby enemies. Left-click **Bloodrage**, the warrior marked **Targets you**. A target card appears below the tracker. Click the selected row again to practice an out-of-combat information ping. A marker pulses in the ping preview at the bottom of the panel.

In step ten, the small Battle HUD replaces the tracker and target card. Left-click the highlighted helmet on the practice minimap to open the **PvP Arsenal dashboard**. Right-click the helmet to hide the dashboard and the entire addon HUD. The helmet stays visible. Right-click it again to restore the panels.

Choose **Unlock PvP Arsenal** to start playing or **Edit HUD** to unlock the addon and arrange your panels right away. On first completion the Battle HUD is centered, with Battle Alerts attached on the right, aligned at the top, and Threat Tracker centered below. Each panel keeps its area visibility rules. Replaying the tutorial preserves your saved layout.

Forecasts, timer reports, callouts and pings appear for up to five seconds at the bottom of the right practice panel. Practice sends no chat or pings, changes no targets and leaves your settings and match records alone. Progress carries across characters, logouts and UI reloads. Combat hides the tutorial until you are out of combat. Use `/pvpa` to bring it back to the center of the screen.

Accounts with existing saved data can continue using the addon after an update. Select **Replay tutorial** beside **Edit HUD** on any Settings page, or type `/pvpa tutorial`. Closing or finishing a replay from Settings returns you to the same page.

## Studio

PvP Arsenal includes one interface, Studio Dark. Open it with the minimap helmet or `/pvpa`. To preview the HUD outside a battle, type `/pvpa edit`.

**Now** shows available gear in a capital, queue times while waiting, objectives during battle, and the scoreboard shortcut at the end. Outside a capital, **Field report** summarizes up to five recent matches in the selected period. Once you play this session, **Session recap** uses all matches in the session. Select a highlight to open its battle report.

In a capital, **Plan your loadout** shows wishlist costs, currency shortages and unmet rank or reputation requirements. Hover over the totals for the breakdown by battleground. With **Settings → Equipment → Item upgrades** enabled, **Ready to buy** prioritizes known item-level upgrades among affordable, unlocked rank rewards you do not own.

Select **View progress** on the Field report or Session recap for your rank goal, estimated battle time, personal records and reputation. Select a reputation row to open its battleground, or select **Activity** to review recorded totals. Changing activity leaves an open report or search in place.

During a battle, **Now** groups objectives by faction. Contested objectives appear under the attacking faction with a countdown when available. Warsong flags and destroyed Alterac Valley forts stay in their home columns. Objectives without a known faction appear once in the shorter column with their current status. On Arathi Basin and Darkspear Islands, recent battle events appear under the two factions. Hover over a truncated row to read the full announcement. The **Team composition** panel compares player counts, average ranks and classes as scoreboard data arrives. Click **Roster** to see both teams or select a class to compare those players. Use the battle HUD to send objective calls.

On **Now**, battleground cards show games, wins, win rate, honor and RP per hour of battle time, and reputation progress. **Compare maps** also shows queue times and marks. Toggle **Including queues** there to change the comparison rates.

On **Now**, select a featured map again for details or right-click for history. Choose **Battlegrounds** in the sidebar to compare all maps. Select **Reports** or **Map details** on a map card to explore that battleground. Use the bookmark beside any match to save it to **Bookmarks**.

The header shows your rank progress, honor, current PvP quest and four battleground mark balances.

The **Honor** bar compares your current balance with the total known honor cost of your wishlist, including items hidden by filters. Hover for the remaining amount or click the bar to open **Wishlist**. When the wishlist is empty or has no known honor cost, the bar tracks the Honor cap instead. The addon uses the cap reported by the game or falls back to 25,000.

Clock icons mark **RP/h** in the Rank section and **Honor/h** in the Honor section. Both rates use the current session, including queues and idle time, just like the HUD. They stay independent of the history period and show a dash when unavailable or viewing an offline character. Click the quest to open **Weekly quests**. Hover over the rank for weekly RP or over a mark count for the battleground name. Select **PvP Arsenal** in the sidebar to return to **Now**.

The purple reputation bar shows points and percentage toward the next standing. At Exalted the bar reads **Maximum standing**.

In **World PvP**, search for players beside the tabs. In **Library** and **Bookmarks**, search by map, date, result or battle ID. Use the outcome tabs for wins or losses. Choose a map from **All battlegrounds** and select **Newest first**, **Oldest first**, **Longest first** or **Highest honor** from the sort dropdown. A checkmark shows the current choice. Scroll to page through the list. Select a row to open its report. The arrows in a report follow your filtered list. **Back to previous view** restores your place.

See the [dashboard screenshots](README.md#dashboard).

## First battle

Select your portrait at the bottom of the sidebar to browse profiles. Each card shows the character’s class in its class color and their PvP rank. The logged-in character uses the live rank. Offline characters show their last saved rank, or a dash if it is unknown. Portraits use the race and body type saved for each character. Skyborne portraits also reflect the character’s faction. If a profile still shows the generic icon, log in on that character once to refresh its details. Hover over the rank bar for points remaining and the estimated battle time. The estimate uses recorded matches with known rank gains and excludes queues. Offline profiles use the last logout snapshot. Log in and out once on each character to populate missing data. Exports, session resets and live tracking always use the logged-in character. The Tools page names that character for export and reset.

Click **PvP Quest** in the header to open **Weekly quests**. The header shows the latest Field of Honor quest in your log. Open the quest list to see your completion total. Quest progress is available for the logged-in character. The client supplies objective text and RP when available. Week 10 shows an unconfirmed objective and a dash for the reward until the client provides them.

Select **Show quest giver** for a Tanaris map inside the dashboard. Wizzik Dustfizz’s coordinates in Gadgetzan (51.8, 27.2) remain visible if the client cannot supply map art. Select **Back to quests** to return. A regular click on a quest row leaves the list open.

**Shift-left-click** the current quest in the header or **Up next**, or a row in **Weekly quests**, to insert its quest link into chat. Press Enter to send it. If WoW has no link for that week, check that the quest is in your log.

Header mark counts use your bags and exclude bank storage. Open **Settings** to configure the gameplay panels. Choose **Edit HUD** to arrange them.

**Now** shows your last three battles and four battleground cards. For **All time**, the battle count and win/loss records on Now, Battlegrounds comparison and individual maps use WoW Statistics when available, including battles played before installation. Losses are games played minus wins. Shorter periods and maps without lifetime counters use saved matches. Games, wins and win rates follow the selected time range on the summary, map cards and map details. Saved win rates exclude undecided matches. Rank and reputation standing show current progress. The selected time range controls hourly rates, recent battles and the time estimate for the next rank. Honor per hour and battles per hour use matches with readable honor and positive duration. Rank points per hour includes completed matches with known rank gains, including zero. All three exclude queue time.

In **Battlegrounds**, switch between **Including queues** and **Battle time only** to compare hourly rewards. Queue-inclusive rates use completed matches where both the wait and the relevant reward are known.

The sidebar shows the selected character’s full **Wishlist** count and the number of **Bookmarks** in the selected time range. Search and list filters leave these counts unchanged.

Select a match in **Library** or **Bookmarks** to open its battle report. Choose **Timeline** to see saved announcements and **Equipment** to inspect gear recorded for that match.

**Late joins** show both the full duration and the time you played in match details. Personal rates use the shorter of the full duration and the time from entry to the end of the match. Late joins without reliable timing are excluded from hourly rates.

Select a personal best in **Progress** to open its battle report. Use the team filter to inspect the scoreboard. **KB** counts killing blows. **HK** counts honor kills, including shared credit. Hover over the abbreviations for details. A dash means information is unavailable.

Hover over an item icon to see its in-game tooltip. This includes equipment, rewards, upgrade components and battleground marks. Shift-click an equipment row or its icon to link the saved item in chat. Older match snapshots may show the base item without enchants.

## World PvP

**World PvP → Rivals** shows only players you mark as **Rival** under **Kill on Sight**. To add one, select an opponent in **Encounters** or right-click them in the **Threat Tracker**. Changing or removing the mark removes the player from Rivals and preserves their history. Rivals appear even with zero fights and are sorted by encounter count using the selected character’s last 500 outdoor encounters. Select **View encounters** to see your shared history. Victories and deaths count confirmed outcomes. Other encounters count toward the total only. Disabling both the tracker and encounter logging stops outdoor scans, including passive KoS sightings. Encounter logging can keep running with the panel hidden.

**World PvP → Encounters** shows the last 500 identifiable outdoor encounters for the selected character. An encounter can be inferred when an attackable opponent targets you while both of you are in combat. This can miss attacks or include an unrelated opponent. Victory requires a readable personal or pet killing blow against an identified enemy. Death requires a hostile player with a fatal hit in the death recap. Other hostile players in the recap appear as encounters. Duels and instances are excluded. Sightings alone do not create encounters.

Right-click an identified enemy in **Threat Tracker** to choose a Kill on Sight reason, view encounters or remove a mark. In **World PvP**, select a player, then choose a reason or **Remove mark** in the side panel. Encounter history is preserved. The list is local to your account and shared by characters of the same faction on the same realm.

Hover an encounter for its subzone, coordinates and fatal spell when available. The addon checks a delayed death recap twice if needed and rejects duplicate hits from an earlier death. A readable killing blow can identify an unseen opponent by GUID when the client supplies a name and a known opposing race.

**Threat Tracker** checks enemy nameplates, target, focus and mouseover every second. It also checks visible party and raid targets every three seconds. The scanner runs independently of HUD redraws. A teal highlight marks your target. A ping icon appears for eight seconds when WoW provides readable ping chat naming one tracked enemy. In battlegrounds, the tracker checks visible players against the current team roster. If WoW confirms a hostile player but hides their identity, a temporary row lasts until the nameplate disappears. If the list is empty, the current hostile player target can also appear until you clear it. These rows show the available name or “Enemy player” and do not support targeting or Kill on Sight. A ping that uniquely identifies an opposing roster member can also show that enemy for eight seconds before you see them. The sender needs no addon. Ground pings, ambiguous names and hidden messages are ignored. “Targets you” marks an enemy targeting you. A red strip marks other Kill on Sight players. Hover for the saved reason, guild, encounter count and last encounter time. Class-colored names fade after contact. Levels are white unless the enemy is more than two levels above you, when they turn red.

**Temporary battleground rows** support direct pings when click-to-target is enabled. Left-click to send an information ping outside combat or an Attack ping in combat without changing your target. If a new row has no available secure button during combat, hover over it and use your WoW ping key. The tooltip shows the available action.

**Left-click an identified enemy row** to target that player with a built-in `/targetexact` macro. The row and macro use the first name and surname when available. Outside combat, left-click the selected enemy again to send an information ping. In combat, Shift+left-click a bound row to send an Attack ping on your **current target**. Both use the game’s ping system. Right-click a row to manage KoS or view encounters. No action bar slot is needed. Combat locks previously assigned names and positions. Those rows can remain as last seen until combat ends. New contacts can appear during combat and become clickable after combat if still visible. A name match cannot reveal a hidden player or guarantee range.

**Settings → Tracking** controls encounter logging and click targeting. When enemy nameplates are off, choose Enable outside combat for broader coverage. **Enemy alerts** controls warnings and three independent sounds. Choose **Threat Tracker** in Settings to set visibility, filters and the row limit. The row limit includes target buttons fixed in place during combat. Additional contacts appear in the overflow count. Changing the limit cannot remove a protected button until combat ends. Choose **Edit HUD** to arrange a sample. The sample stays visible until you finish editing, even when no enemies are nearby. Sample names cannot target anyone. A faded entry during play normally lasts up to 15 seconds after contact.

A purple ability icon and countdown show stealth warnings for 15 seconds. A question mark before the countdown means the tracker inferred a possible disappearance. Hover for the ability name. The countdown measures warning time. It does not reveal invisible players or tell you whether stealth is still active. **Possible stealth** is opt-in under **Enemy alerts** and requires a recent close-range check on a rogue or druid. Confirmed stealth warnings remain enabled by default. Stealth warnings also appear in **Kill on Sight only** mode. This filter disables the ordinary nearby enemy sound. Turning off **Stealth warnings** disables **Possible stealth**, **Prominent warning** and **Stealth sound**. Dimmed settings keep their saved choices. Sounds default to off.

## Session panel

Your session starts automatically when you enter your first battleground. Time in the initial queue and any Honor or RP gained before entry are excluded. Later battlegrounds, queues and idle time count toward the same session. Use **Settings → Tools → New session** or `/pvpa session` to start a fresh session immediately.

Using `/reload` keeps your start time, Honor and RP gains, and session matches. If you disconnect, reconnect on the same character within 15 minutes to continue that session. Time disconnected counts toward elapsed time. The addon starts fresh after a detected logout or quit. Recovery depends on WoW saving addon data during the disconnect.

Gold shows honor gained and mint shows rank points gained. Each hourly rate uses elapsed session time. Spending honor does not reduce the session gain. The rank point estimate uses the larger of measured progress and positive rank currency changes to avoid counting the same reward twice. A dash means no reading yet. Hover over the rank bar for points remaining. When the client reports a positive weekly cap and a readable weekly total, the journal header shows earned RP against that cap. Hover the rank bar in the journal or idle HUD for the remaining allowance. Offline profiles show the last saved week.

## Controls

Click the helmet on the minimap to open or close the journal. Right-click to hide or restore the addon panels without changing saved settings. The minimap icon stays visible. Panels with active secure buttons may stay visible until combat ends. Use `/pvpa settings` or choose a group under **Settings** in the main sidebar. **Tools** puts match export, session reset and diagnostics on one page. Drag the icon around the rim to save its position. Use `/pvpa minimap` to show it and restore its default position at the lower left.

Each settings category fits on one screen. A highlighted switch at the top controls the main feature where available. Related options are indented under their headings. Hover over compact rows for details. Use the arrows beside a value to step through choices, or click the value to advance and right-click to go back.

Turning a feature off greys out its dependent settings and keeps their saved values. Hover over a greyed-out control to see which switch enables it. Some switches affect other menus. For example, turning off **Threat Tracker** disables **Click to target** and **Enemy alerts** while **Track encounters** stays available. You can still preview the buff reminder while reminders are off.

### Dashboard scale

Open **Settings** and drag the **Dashboard scale** slider below the category list. The percentage changes as you drag. Release to resize the entire dashboard across all pages and characters. The range starts at 50% and goes up to 200% when there is room on screen. **Reset to 100%** restores the original size, which fits the window to your display. Gameplay panels keep their own scales in **Edit HUD**.

### Panel visibility

Under **Settings**, choose **Battle HUD**, **Battle Alerts** or **Threat Tracker**. Each page has an enable switch and five area switches. The settings apply across characters. Disabling a panel preserves its area choices. Combat can delay changes to panels with protected buttons.

| Area | Battle HUD | Battle Alerts | Threat Tracker |
|---|---|---|---|
| Open world | On | Off | On |
| Capital cities | On | Off | Off |
| Battlegrounds | On | On | Off |
| Dungeons | Off | Off | Off |
| Raids | Off | Off | Off |

In **Battle Alerts**, choose **Battlegrounds** under **Alert feed** to show reports during matches. A confirmed timer supplies 60-second, 30-second and battle-start alerts even when battleground chat is silent. The four area switches under **Hide when empty** control where the empty header and mute button appear. Turning on **Hide when empty** disables these switches and keeps their saved choices. Disabling the feed leaves ping sounds, callout wheels and buff reminders under their own settings. The minimap shortcut temporarily hides the panels.

Threat Tracker stays visible in enabled areas and shows a header count only when it detects matching enemies. Turn on **Settings → Threat Tracker → Hide when empty** to show it only when there are matching enemies. Instance contacts stay out of World PvP encounter history. When the HUD is hidden, attached panels use their separate positions. In combat, secure buttons may delay hiding a panel until combat ends. Edit HUD still displays samples.

### Missing buff reminders

**Settings → Battle Alerts → Missing buff reminder** defaults to on for priests, druids, mages and paladins and off for other classes. An explicit choice overrides the class default across your account. Choose **Preview buff reminder** or type `/pvpa buffpreview` outside combat to see four sample icons, even during an active battleground. The preview cannot cast or post. Use the same command again or click **×** to close it.

The live reminder shows a horizontal row of gray-red icons for buffs confirmed missing on your character. It checks Fortitude, Mark of the Wild, Arcane Intellect (except on warriors and rogues) and any one paladin blessing. Group versions and buffs cast by teammates count. The check works before the raid roster loads, so it may list a buff no teammate can provide.

Hover over a buff to see its name. Left-click a spell you know to cast on yourself without changing targets. When available, **Prayer of Fortitude**, **Gift of the Wild**, **Arcane Brilliance** or a **Greater Blessing** replaces the single-target spell. Paladins can right-click their icon to cycle through blessings. Group spells may consume reagents.

- Drag the **move icon** to save the position for both the preview and live reminder. Hover over it to see the gate timer.
- The **bell** toggles **Do not show again**. A red × on the bell means future reminders will turn off when the strip closes. Turn **Missing buff reminder** back on in Battle Alerts to restore them.
- The **chat bubble** checks your buffs again and asks for the ones you still need in instance chat. Nothing posts automatically.
- **×** dismisses the reminder for this match. The strip also closes when you post your request or the battle starts.

**Buff reminder time** defaults to **On entry**. The addon starts checking as soon as it detects that you’re waiting for the gates, even before a countdown arrives. Left-click or right-click the setting to cycle through **On entry** and timed options from 5 to 30 seconds before the gates open. The live reminder works even if the Battle HUD or Battle Alerts panel is hidden. It stays hidden in combat and when you join a battle already in progress.

The strip checks your buffs every second and removes each icon when its buff arrives. It disappears when there are no confirmed gaps. WoW can hide buff information in battlegrounds. Use `/pvpa buffs` to see which buffs the last scan could verify.

### Edit HUD

Outside combat, hold **Alt** and drag any visible HUD panel with the **left mouse button**. Release to save its position immediately. The Battle HUD carries its attached panels with it. Drag Battle Alerts or Threat Tracker along an edge to slide it, or pull it away to detach it. If combat starts during a drag, the previous position is restored.

Choose **Settings → Edit HUD** or type `/pvpa edit` outside combat. Drag the title to move the editor. Choose a map and preview state from the two dropdowns, then select the panel to adjust. **Flag carried** is available for Warsong Gulch and Darkspear Islands.

At **100%**, the HUD follows WoW’s UI scale. Drag the **Scale** slider to preview sizes from 50% to 200%, click the percentage to type an exact value, or drag the sample’s bottom-right corner. Choose **Reset to 100%** beside the slider to restore the selected panel’s scale. Attached panels resize with their parent. Dashboard scale stays independent.

- **Battle HUD** shows the main panel.
- **Battle Alerts** attach to the right of the Battle HUD by default, with the top edges aligned. Choose **Separate** for independent position and scale or **Attached** to follow the outside edge of another panel. If you previously showed alerts inside Battle, they now use their last separate position or the top center of the screen.
- **Threat Tracker** attaches below the Battle HUD by default. Choose **Separate** to move and scale it independently.

Use the controls beside **Width** to change the available space without resizing text or icons. Click the value to enter an exact width. Battle HUD and Threat Tracker accept 320–600 UI units (default 368). Battle Alerts accepts 240–520 (default 272). Attached panels keep their own width.

Choose **Attached** and pick the panel to follow under **Attach to**. Drag the parent to move the group. Drag a linked panel along the edge to slide it or around a corner to change sides. The dashed preview shows the drop location. Pull away until you see **Release to detach** or Shift-drag to detach immediately. Choose **Attached** again to restore the previous link. Attached panels inherit their parent’s scale and follow changes in height. A hidden parent keeps its saved links.

Use **Panel gap** to change the space between attached panels. Shift-click adjusts the gap by ten. Occupied edges and circular links are unavailable.

In Edit HUD, use the X and Y minus and plus buttons to nudge the panel one unit at a time. Shift-click moves it ten units. Click an X or Y value to type a signed coordinate. Enter or Tab applies it to the draft. Escape cancels the entry. X and Y measure the panel’s top center relative to the center of the screen. Switching back to **Separate** restores the last independent position. Hidden panels appear dimmed so you can still arrange them.

Use **Grid** to toggle snapping for all three panels. Shift-drag to bypass snapping. Typed coordinates and the minus and plus buttons allow fine adjustments.

**Reset layout** previews default placement, positions, widths, scales, grid and snapping for all three panels. **Save** applies the layout to all characters. **Cancel**, Escape or a second `/pvpa edit` discards the draft. The journal returns to the page you were on if it was open. Combat or a change of battleground closes the editor and discards unsaved changes. Live tracking continues while you edit.

### Battleground views

Outside battlegrounds and on the match results HUD, click the grid button in the upper right to open the dashboard. Right-click the HUD background for settings. In a battleground, the view button cycles through **Small**, **Score** and **Objectives** with either mouse button. Each of the four battlegrounds remembers its own view across characters. Click a map’s view in **Settings → Battle HUD** to cycle it before queuing. Existing settings supply the initial view for every map.

While combat locks the objective buttons, the HUD keeps the rows aligned. The view button and Settings show the pending view. You can cycle again to change it or return to the current view to cancel. The last choice takes effect after combat. Changes to the space for reputation and the Warsong Gulch match point reminder also wait for the buttons to unlock. Outside battlegrounds the HUD stays compact and grows to fit active queues. The rank bar shows current and required points on the left and the percentage on the right. Hover for points remaining. The HUD uses your active faction’s artwork. The dashboard follows the selected character.

- **Small** keeps the banner, clock, honor and optional reputation bar. In Arathi Basin and Darkspear Islands, the estimated time left appears beside the score when available.
- **Score** adds faction scores, progress bars and score icons. In Arathi Basin and Darkspear Islands, the forecast and base target appear below the faction scores.
- **Objectives** adds objective rows and timers below the score section.

Use the map and state dropdowns in **Edit HUD** to preview all four maps, countdowns, warnings, results and the outside-battle layout. The Battle Alerts sample loops even when announcements are off. Previewing a state leaves your battleground view unchanged.

After a match, the scoreboard shows the result and duration below the rewards. Expand it to see two rows of single-line cards for 35 seconds. The first row shows **KB** (killing blows), **HK** (honor kills, including shared credit) and deaths. The second shows damage and healing. The match and history update for delayed rank points during that window, even after leaving the instance or dismissing the summary with `/pvpa live`. Starting another match closes the previous reward window. Without an explicit payout, rank points are estimated from changes since entry.

### Reading the objective panel

When you join a battle in progress, the HUD reads current scores and objectives as the client supplies them. A dash means the score is still unavailable. In Warsong Gulch, captures announced after a late join cannot establish the starting score. In Alterac Valley, a plus marks a minimum count when some fortifications are unknown.

Objective timers appear in gold beside the name, with a thin progress bar underneath. In Alterac Valley, an ellipsis indicates an assault with unknown timing. Long names can shrink to fit beside the timer.

Stripes on both sides of the shaded row mark your current objective in the **Objectives** HUD and on **Now**. The highlight matches the callout icon and switches between mint for defense and gold for attack. PvP Arsenal checks the subzone and minimap name first. If neither identifies an objective, it looks for a nearby map pin when WoW provides coordinates. In Warsong Gulch the highlight follows the base you’re in, even if its flag is away. Between objectives or without a reliable location, the highlight clears.

In Objectives, Arathi Basin and Darkspear Islands show live points above the icons of bases each faction holds. Hover over an icon to see its name. Both battlegrounds keep the last valid score and pause estimates when score updates are missing or move backward. In Warsong Gulch and Darkspear Islands, a white highlight sweeps across the flag bar while a player carries the flag. On late entry the addon checks live flag markers, visible carrier buffs and objective tooltips. With a loaded score and five seconds of readable map updates without a matching carrier, it assumes the flag is home. Hidden carriers or dropped flags can make this inference inaccurate. Battleground announcements take priority.

**Settings → Ping sounds** lets you enable a short ping for player calls, game objective updates or both. Both switches default to off. Click **Ping style** to cycle through Original (default), Boosted, Double Ping and Rising Ping. Right-click to go back. Both alert types use the selected sound. Adjust **Ping volume** in 25% steps and select **Play ping** to check the sound. Pings use the Sound Effects channel. You can preview a sound while muted. Repeated copies of the same game announcement within two seconds produce one ping even with the feed hidden.

**Battle Alerts** combines player calls with battleground countdowns, captures, assaults, flag changes and Alterac Valley Herald reports. Click the announcement icon to mute or unmute audio without hiding calls. A red X marks muted audio. Unmuting with both categories off enables pings for both. If volume is zero, unmuting restores it to 100%. Alerts appear newest first. The alert panel stays separate in every HUD view. The panel shows up to **5 alerts** by default. Choose **Visible alerts** in Battle Alerts settings to show between 1 and 10 at a time. Identical player calls share one row and play one ping. Each alert lasts **10 seconds** by default. Choose 5, 10, 15, 20 or 30 seconds under **Settings → Battle Alerts → Alert duration**. Every repeat moves the alert to the top and restarts its timer. The number in “3 Incoming” is the enemy count. Rows and tooltips show the alert without sender names, addon labels or source tags. A new enemy count or Clear replaces the previous call for that objective. Enable **Battle Alerts → Hide when empty** to hide the header and mute button between calls. Otherwise, the header and mute button remain visible between calls. Use **Settings → Battle Alerts** to disable the feed. Change placement in **Edit HUD → Battle alerts**. Calls stay in memory and never change ownership or capture times.

**Testing Battle Alerts** — Type `/pvpa testalert` to show a local sample for the selected duration without sending chat. Your calls use the same format as everyone else’s. An alert can appear before the message returns from chat, so the alert alone cannot confirm delivery.

**Other addons** can trigger announcements through readable instance, raid, party and battleground chat, including leader messages and raid warnings during a match. Hover for the full objective name and alert text. Supported English patterns include BG Defender Forever, Incoming-BG, IncBGS, Incoming and IncCaller callouts. Examples include `ST - 3 incoming`, `GM clear` and `Attack Farm - 2 defenders`. SAFE and All Clear appear as Clear. OMW appears as On my way. Warsong FC and EFC directions identify the flag being carried. Custom formats and private addon messages are outside this parser.

**Warsong Gulch wheel** — Open your flag row for EFC (enemy flag carrier) or their flag row for FC (friendly flag carrier). The wheel starts on Going out, leaving the pickup base. Right-click the center for Going in, approaching the scoring base. Press 1 for tunnel, 2 for ramp, 3 for graveyard, 4 for flag room, 5 for roof or C for midfield. For example, call `EFC out our Tun` on pickup and `EFC up their Ramp` across midfield. FR and Roof report a position on the selected side. Mid is neutral. Routes are player reports.

**Match updates** — When a forecast is available, a chat bubble appears beside **Estimate**. Left-click the row or its base target to share the projected time left and outcome in instance chat. The base target stays on your HUD. The bubble turns into a green check for two seconds when your message appears in chat. Darkspear’s approximate target assumes equal income per base and no more flag deliveries. In Warsong Gulch, click the score for captures needed. In Alterac Valley, click the score for surviving bunkers and towers.

**Flag respawns** — In Warsong Gulch, only the captured flag shows an estimated 10–14 second countdown. The Darkspear Islands center flag shows 20–25 seconds. The range counts down to the expected return window. “Confirming” means the window has elapsed without a reset announcement. Click the timer bubble to share the estimate.

**Objective timers** — A chat bubble marks timed assaults, flag drops and flag resets. It briefly becomes a green check when your message appears in instance chat. Left-click the chat bubble to share the objective, attacking faction when known, and time remaining in instance chat. Outside combat, these reports use the same instance chat macro as the callout wheel.

**Sharing in combat** — WoW locks macro updates in combat. You can still click timers, scores and estimates when WoW confirms that addon chat is unrestricted. Each click checks permission again and uses the latest value. If permission is restricted or unknown, the controls stay inactive. If WoW rejects a send, combat sharing stays off for the rest of that match. Nothing opens a draft or queues a message for later.

**Callout wheel** — Each objective has its own shaded row. Hover to highlight the row, then click the name, countdown, progress bar or action icon to open the wheel. The wheel opens with **Cancel** under your cursor. Near an edge or corner, it shifts just enough to stay fully on screen. It stays in place as you move to a segment. Right-click for the alternate wheel. Gold crossed swords indicate attack. A mint shield indicates defense. Hover opening is off by default. Enable **Settings → Battle Alerts → Open wheel on hover** to use it. Outside combat, hover over one action icon for 0.5 seconds to open the wheel. In combat, hover opens it immediately. Moving away cancels the wait. Click a segment or press 1 through 5 for counts (5 means 5+), or C for Clear or Attack. These shortcuts temporarily replace existing bindings while the wheel is visible, including the 0.4-second closing delay. Turn on **Battle Alerts → Mouse-only wheel** to keep your usual key bindings. Changes to protected buttons take effect outside combat. Move outside for 0.4 seconds to dismiss it. Enemy-held objectives offer Attack or a count of defenders. Other objectives offer incoming counts or Clear. Right-click the center to switch wheels. If ownership changes during combat, an R on the icon indicates you should switch wheels. Left-click **Cancel** in the center of any wheel, including both Warsong Gulch directions, to close it without sending a message.

WoW locks secure buttons during combat. If ownership changes during combat, the icon changes and a small R appears in the corner. Right-click for the current mode until combat ends. A wheel that has not been configured yet stays inactive until combat ends.

Alterac Valley uses contested map IDs alongside Herald calls. When WoW supplies remaining time, the HUD uses it. Otherwise a newly observed assault uses a 301-second estimate. The ID pairs and duration were checked against [Capping’s Alterac module](https://github.com/BigWigsMods/Capping/blob/master/Modules/AlteracValley.lua).

Solid bars mean control. Filling bars are estimated capture times in minutes and seconds. Blue means Alliance, red means Horde. A gold clock marks an assault both below the faction score and beside the objective name. When you join mid-match, the first snapshot establishes ownership. An assault already in progress shows Contested without a countdown if the start time is unknown. The game must confirm the new owner at the end of a capture. The addon checks Blizzard’s named objective icons, map markers and battleground announcements. Live ownership can cancel an estimated capture early. English has the broadest support, with partial German recognition. Joining late or missing an announcement can leave ownership or timing unknown.

- **Arathi Basin** tracks the five bases and estimates the race to 2,000. When you join late, the estimate waits for a score above zero. It assumes pending assaults finish uncontested and no new assaults occur. The hold target assumes all five bases are assigned immediately. Close races are flagged. The timer estimate uses the [Forever resource rate table](https://conquestcapped.com/guides/wow-forever/arathi-basin-battleground/). The HUD assumes Alliance on the left and Horde on the right when reading paired resource widgets.
- **Darkspear Islands** shows the four [named bases](https://playermanual.com/games/world-of-warcraft/forever/pvp/darkspear-islands/) and center flag. The flag name turns blue for an Alliance carrier, red for a Horde carrier and white when no carrier is known. The flag bar is white at half opacity at the base and uses the carrier’s faction color at full opacity during a run. The forecast can appear after eight seconds when each scoring team has had at least three scoring ticks. Slower updates use a 25-second observation window. Each team's pace is measured between observed score increases. If base ownership is unknown, both teams must show scoring progress before an estimate appears. If a team holds a base but gains no points for more than 20 seconds, the estimate pauses until scoring resumes and enough fresh data is available. Changes in the number of bases held or score gaps longer than six seconds restart sampling. Shorter interruptions pause the forecast without discarding the measured pace. Score jumps above 40 points count toward the total but are excluded from the scoring rate. Future [flag deliveries](https://worldofwarcraft.blizzard.com/en-us/news/24307308/) can shift the result.
- **Warsong Gulch** keeps the Alliance flag name and icon blue and the Horde flag name and icon red. At home the bar is white at half opacity. When carried, the bar shows the carrier’s faction color at full opacity. The score keeps the last known capture counts between updates. If you see the opening countdown, the addon can also count captures from battleground announcements.
- **Alterac Valley** starts at 4/4 per faction. Alliance counts surviving bunkers and Horde counts surviving towers. Each destroyed building removes one point and a quarter of its faction’s bar. A muted cross replaces its icon. Contested buildings keep their point and show a gold clock until destroyed. A plus means a minimum count, and a dash means unknown. Small view shows your faction’s remaining buildings first. Hover over an icon for its name and status. Your home objectives are on the left and enemy home objectives on the right. The colored bars show current control or the attacking faction. Snowfall Graveyard is shared. These maps do not have a predictable finish time from a resource rate.

The design draws on [Capping](https://www.curseforge.com/wow/addons/capping-bg-timers), [Forever BG](https://www.curseforge.com/wow/addons/forever-bg) and the [timer conventions of Forever Simple Battleground Timers](https://www.curseforge.com/wow/addons/forever-simple-battleground-timers). No additional addons are required.

## Slash commands

| Command | Action |
|---|---|
| /pvpa | Open or close the journal |
| /pvpa tutorial | Replay HUD practice or return to your current step |
| /pvpa edit | Open the HUD editor or cancel the current draft |
| /pvpa live | Dismiss the match summary |
| /pvpa hud | Toggle visibility |
| /pvpa minimap | Show the minimap helmet and reset its position |
| /pvpa settings | Open the settings menu |
| /pvpa session | Start a new session without clearing records |
| /pvpa gear | Open the gear catalog |
| /pvpa undorepair | Restore the original counters for all repaired matches on the account |
| /pvpa export | Select match CSV for copying |
| /pvpa threats | Show nameplate and row counts, then a breakdown of skipped units. No ID includes players shown as temporary rows. |
| /pvpa testalert | Preview a local battle alert without sending chat |
| /pvpa debug | Open Settings → Tools for diagnostics |
| /pvpa buffpreview | Toggle a sample of the missing buff strip outside combat, including in an active battleground. |
| /pvpa buffs | View the last personal buff scan, including any buffs WoW hid and the reminder text. |
| /pvpa blocked | Copy the latest blocked and forbidden action reports |

In **Library**, choose a battleground and select a match to see its roster. Use the header arrows to select Session, Today, 7 days, 30 days or All time. Today uses the client clock. After a fresh login, **Session** stays empty until you enter a battleground or start a session manually. Reloading the UI preserves the current session.

## Match history repair

On the first login after updating, PvP Arsenal checks each character’s saved matches once. Earlier versions could keep high values from the previous scoreboard. The addon corrects a counter only when it is higher than your current roster row and exactly matches your previous roster row. Both matches need a unique player match by name, class and faction, complete combat counters and a known result. Current scoreboard honor must also agree with both the recorded honor payout and the change in your balance. Matches without enough evidence stay unchanged.

A chat message reports the number of matches corrected. The original values stay with those matches. Use `/pvpa undorepair` to restore them **across all characters** without losing newer games. The automatic repair will stay off after undo.

## Coverage

The session HUD uses positive honor changes since the session began. Map efficiency uses recorded rewards and personal battle time. CSV exports include personal seconds, late joins, reputation, honor source and observed honor alongside the original columns. Unknown or partial results don't count as losses. Dashes mean unavailable. Gear snapshots contain equipped item IDs. The rank list follows Blizzard's published progression overview (https://worldofwarcraft.blizzard.com/en-us/news/24303316). Verify prices and requirements in the client.

The client controls access to scores, player names, widgets, currencies and system announcements. The addon doesn't use unrestricted combat log access. No whisper or group chat is stored. Names and game announcements remain local. The scoreboard keeps the most recent 100 match rosters, with up to 2,000 matches per character in account SavedVariables ForeverPvPDB. Back up `PGPvPArsenal.lua` after exiting WoW before clearing data. Match export excludes rosters.

## Live verification

1. Check the loading message and all four maps in Edit HUD. Try changing scale and moving panels. Check both Save and Cancel.
2. Queue, accept, check expansion, and compare the objective feed with the default UI.
3. At match end stay on the scoreboard for six seconds. Compare winner, duration, personal numbers, currency changes and rank against Blizzard's panels.
4. Leave, then use `/reload` and confirm one entry in Library and the same session gains on the HUD. Review **Settings → Tools → Diagnostics** for unsupported events.

Run `luajit test.lua`, `luajit test-designs.lua` and `luajit test-release.lua` from the project root for the simulated checks. They don't validate the live API.

## Battleground updates

During a battle all three sizes show the clock on the left and honor gained with the hourly rate on the right. Rank points return after the match. Live honor uses increases since entering the match when the currency is available. Final results, history, CSV and analytics prefer the same scoreboard honor, including zero. If no score is available, a positive observed gain can serve as an estimate. A tilde marks estimates in history and on the result HUD. Hover the result honor or match totals to compare sources. Observed gains can include other rewards earned inside the battleground.

Studio Dark’s live **Now** view shows honor gained since joining the battle. WoW can allow a combat number to appear on screen while restricting its use in calculations. These display-only numbers are never saved. A dash means no value is available to display. The final report uses the readable scoreboard after the battle.

The HUD, dashboard and practice previews use WoW’s battleground map icons and faction flags. In Warsong Gulch, bright flags show captures and dim flags show unfilled slots. If the client cannot supply map artwork, the addon keeps a fallback symbol visible.

PvP Arsenal requests a score refresh every five seconds when supported, listens for UPDATE_BATTLEFIELD_SCORE, and checks both the personal record and your roster row. The final roster takes precedence for readable personal scores, including zero. The server controls delivery. After 20 seconds without a score event or changed values, the expanded panel shows the age of the last update and suppresses unconfirmed zeroes. If WoW withholds values, the addon cannot recover them. Compare with the native scoreboard and the final totals.

The pre-match clock counts down in gold, turns red for the last ten seconds and switches to mint elapsed time at the start. Before the first warning, Est. uses a two-minute preparation window and the instance age when available. A PvP start timer or battleground countdown message replaces that estimate. Waiting means the game has not supplied enough timing information.

Enable **Settings → Battle HUD → Reputation bar** to show faction progress, percentage and reputation gained this battle above the timer and honor. All four battlegrounds are enabled by default. Use the switches below **Reputation bar** to hide the bar in individual battlegrounds. **Hide Exalted** is on by default. Turn it off to show a full bar for Exalted factions. These filters only affect the HUD.

Hover over the bar for your standing and points remaining, or over the gain for rep per hour. The result HUD keeps the final gain and rate. The dashboard shows gains in recent battles, history and match details, plus totals for the selected period and battleground. At Exalted, new gains stop. Previously recorded gains stay visible in the journal and period totals, even with the HUD bar disabled.

The account-wide setting defaults to off and controls visibility. Tracking starts with the first readable faction standing in each battle, even if you enable the bar later. The bar stays hidden when faction data is unavailable. Totals skip battles without a recorded gain.

### Dashboard performance

Match history is the source for dashboard statistics. The addon builds totals, map records and personal bests together on first use for each time range. It reuses these summaries until a match finishes, a late score changes a result, or the time range changes. Caches are kept in memory and rebuilt after a reload.

The HUD continues to update the clock, objectives and honor live. Combat statistics update on scoreboard events. A fallback reads cached scores after three seconds without an initial event or seven seconds without another event.

### Blocked actions

If WoW reports that PvP Arsenal triggered a blocked or forbidden action, type `/pvpa blocked` or choose **Settings → Tools → Blocked actions → Report**. Copy the newest entry, including the activity and stack if available. The chat hint appears once per function per UI session. Rapid repeats within two seconds share one entry and a count.

PvP Arsenal saves the last 10 incidents across characters in `ForeverPvPDB.blockedActions`. Each includes the time, function, addon version, combat and panel state, death or ghost status when available, and up to 16 activity labels from the preceding 20 seconds. Labels include clicks, movement, spell attempts and callouts. The log excludes player names, spell targets, chat text and macro contents. Only the incident reports persist across reloads.

The event stack lists available Lua source locations and native function names. It can show where WoW reported the block even when the earlier cause is missing. Use nearby events as clues when reproducing the issue.

### Troubleshooting slowdowns

Open **Settings → Tools → Diagnostics** after a warning and copy the newest rows. The addon keeps up to 60 one-minute summaries per character, saved with the normal addon data. The newest minute may be incomplete. The report contains timestamps, counts and any unavailable game event names.

The first columns count received events, including live widget and map notifications and scoreboard updates. Compare these with the number of batches processed, map scans, roster reads, HUD draws and score requests. The regular one-second refresh also contributes to the totals. A high event count with few scans means batching is working. Related updates within 200 ms share a batch.

During a match, chatReadable counts readable group messages, chatHidden counts unavailable messages and chatMatched counts recognized chat calls. Local previews do not increment those counters. The restricted column counts skipped table reads. chatAttempts counts secure callout clicks, chatEchoes counts matching messages seen from your character, and chatFailures counts manual draft failures. Neither column is a count of all Lua errors. If possible, include the exact warning and time with the report.

In the debug report, summaries counts historical summary builds and pages counts dashboard redraws, including manual navigation.

## Team composition

Click the crossed swords in the battleground HUD or **Roster** on **Now** to compare Alliance on the left with Horde on the right. Player counts sit beside or below the faction names. The chevrons and faction-colored numbers in the center show average PvP rank. Hover over either the icon or the number to see how many players contributed to that average. A dash means information is unavailable.

The center bars use the same scale for both teams. A dot matching the class color appears on the side with more players of that class, left for Alliance and right for Horde. Ties and rows with an unknown count have no dot. Select a class to filter both rosters. Select it again or click **All classes** to clear the filter. Counts and average ranks always describe the full teams.

The banner shows the current battleground. Ranks line up beside the center bars, with class-colored names on the outer edges. Your row is highlighted. Each side fits 15 rows per page, including headings. Browse each team independently with the arrows below the list.

Click **Group by** to cycle between **None**, **Class** and **Rank**. Right-click to cycle back. Rank groups run from 14 down to 1, with unknown ranks last. The class filter works in all three modes. Click a heading to fold or unfold that group on both sides, or use **Expand all** and **Collapse all**. The roster remembers collapsed classes and ranks separately.

Choose **Summary** for a compact comparison. Select any class in Summary to open its roster, or use **Full roster** to return to the last filter. Drag the banner to move the window. Your layout, filter and group preferences are saved across matches and UI reloads.

## Battleground gear

Open **Rewards → Faction** and choose a battleground to browse reputation and quest rewards. **Honor** lists purchases without a rank requirement.

Open **Rewards** or **Wishlist** from the sidebar. Open **Class & specialization** and hover over a class with a right arrow to see its specializations. The class stays highlighted as you move to the submenu. Each specialization uses the same icon as its gear. Select a specialization to filter gear, or click the class itself to see all its sets. **All classes** clears both choices. Each page has its own filters and **Reset filters** button. With **Remember filters** enabled, each character keeps separate selections for the two pages. When your wishlist is empty, select **Open Rewards** in the message to browse gear. Use the plus to add an item to your wishlist and the red minus to remove it. Wishlist totals include saved items hidden by filters.

The **Marks** column pairs each battleground’s in-game icon with the required quantity. A red number beneath it shows how many more you need. Disable **Missing requirements** in Equipment settings to hide the shortfalls.

On **Rewards → Rank**, open **Ranks** to select one or more ranks. The list updates with each click. Click outside the menu to close it. Choose **All ranks** or deselect the last rank to show the full list. Rank selections apply only to this tab.

The **Rewards** header also offers Honor, Epic sets and Faction. The Faction tab includes a battleground dropdown. Changing battlegrounds resets the standing filter.

Filter by equipment slot and class or specialization. **Affordable** requires known prices and sufficient balances. **Unlocked** checks rank, required character level and reputation. Rank items with an unknown level stay out of Unlocked and Ready to buy until their data loads. The level is the requirement to equip or use an item. Check the vendor for purchase restrictions. Neither filter assumes quest completion. Offline profiles use equipment saved on logout. **Settings → Equipment** controls filter memory and item comparisons.

Item IDs, reputation requirements, seal upgrades and honor costs were checked against [DungeonJournal 4.0.3](https://www.curseforge.com/wow/addons/dungeonjournal/files/10662723). No other addon is required. The client supplies localized item names and icons. DungeonJournal does not list prices for all reputation items. Opening a merchant records readable prices for catalog items locally per character. Prices appear as **Price unknown** until available. Recorded prices can vary with discounts and override the reference values for the same client build. After a build change or when upgrading from a version that did not record builds, the addon uses the reference price if available or shows **Recheck vendor**. Revisit the merchant to refresh the price.

For Darkspear Islands, [Alliance vendor lists](https://www.azebott.com/npc/263569-bryanna-embreeze) disagree with [other references](https://azeroth.wiki/forever/creatures/bryanna-embreeze) about eight level-28 items. Each variant appears only after an Alliance character sees that offer at a merchant on the current client build.

## Rank gear

Open **Rewards → Rank** to browse all fourteen ranks. The selected character sets the faction and default class. Use the class dropdown to preview another class or All classes. Upgrade prices include only missing components. A green check on the rare item or seal means you already own it. The price and Affordable filter exclude its honor, marks and coin cost. The active character includes equipped items, bags and bank. For offline characters, only saved equipment is available.

## Wishlist

**Settings → Equipment → PvP item indicators** is on by default. In Blizzard bags and vendor lists, a gold star at the top left marks a favorite and an icon at the top right identifies a specialization. Shared items have no specialization badge. Hover over a PvP reward to see the set specialization, required rank when applicable and favorite status. These indicators always use the logged-in character’s favorites.

Click the plus beside an item in **Rewards** to add it. Use the red minus beside a wishlisted item to remove it.

The wishlist header shows total costs and what you still need across all saved items, including those hidden by filters. Missing marks are calculated separately for AV, WSG, AB and DI. The header also lists unmet rank, level and reputation requirements. A question mark means the current balance or standing is unknown. Hover for the full breakdown. The total excludes owned upgrade components. Each copy of a shared seal covers one upgrade. Individual rows show what each upgrade would cost on its own. Unpriced items are flagged and excluded.
