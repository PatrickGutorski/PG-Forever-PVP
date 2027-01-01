# Installing PG Forever PVP

PG Forever PVP targets World of Warcraft Forever 1.60.1. The AddOns list and in-game interface still show **Forever PvP**.

**Upgrading from `ForeverPvP`?** Follow [Updating and saved data](#updating-and-saved-data) before starting WoW.

## Download and install

1. Download [PGForeverPVP.zip](https://github.com/PatrickGutorski/PG-Forever-PVP/releases/latest/download/PGForeverPVP.zip).
2. Extract the archive and find the `PGForeverPVP` folder. It includes the `StudioDark` subfolder.
3. Copy that folder into your Forever client's `Interface/AddOns` directory. Create `Interface` and `AddOns` if needed.
4. Confirm this layout:

   ```text
   <Forever client>/Interface/AddOns/PGForeverPVP/PGForeverPVP.toc
   <Forever client>/Interface/AddOns/PGForeverPVP/Engine.lua
   <Forever client>/Interface/AddOns/PGForeverPVP/Media/
   <Forever client>/Interface/AddOns/PGForeverPVP/StudioDark/
   ```

5. Restart the client. At character selection, select **AddOns** and enable **Forever PvP**.
6. Log in. On a fresh install, follow the highlighted HUD controls through the [ten practice steps](GUIDE.md#first-login) and select **Unlock Forever PvP** or **Edit HUD**. You only need to do this once per account.
7. Click the helmet minimap icon to open the journal. Use `/fpvp minimap` to restore the icon if needed.

Copy the entire addon folder, including all media files. Development files such as `design`, `previews`, and `test.lua` are not required. No other addon is required.

## Updating and saved data

Exit WoW completely. If your installed folder is already named `PGForeverPVP`, replace it with the new folder and leave `WTF` intact.

When switching from `ForeverPvP` for the first time, WoW will look for your settings and match history under the new filename. Before the first login, follow these steps.

1. Move the old `ForeverPvP` folder out of `Interface/AddOns` so only one copy loads. Move any standalone `ForeverPvP_Studio` or `ForeverPvP_StudioDark` folders out as well.
2. In each account’s `WTF/Account/<account>/SavedVariables/` folder, copy `ForeverPvP.lua` to `PGForeverPVP.lua`. Keep the original as a backup. If the destination already exists, back up both files and check which has your latest history before replacing anything.
3. Install `PGForeverPVP` as described above, including its `StudioDark` subfolder. Restart WoW and check your history in **Library**.

## Troubleshooting

- **Addon not listed:** check the manifest path above. Do not copy the whole GitHub project folder into AddOns or nest one `PGForeverPVP` folder inside another. Restart the client after correcting the layout.
- **Journal icon missing:** enter `/fpvp minimap` to show the icon and restore its default position.
- **Silent pings:** Check Sound Effects in the game and Ping volume under Settings → Ping sounds.
- **Wrong client version:** this project targets Forever 1.60.1; compatibility with other WoW clients is not established.

See the [README](README.md) for gameplay controls and feature details.
