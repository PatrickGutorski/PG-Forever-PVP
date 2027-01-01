# Installing Forever PvP

Forever PvP targets World of Warcraft Forever 1.60.1.

## Download and install

1. Download the latest [ForeverPvP.zip](https://github.com/PatrickGutorski/WoWForeverPvPAddon/releases/latest/download/ForeverPvP.zip).
2. Extract the archive and find the `ForeverPvP` folder. It includes the `StudioDark` subfolder.
3. Copy that folder into your Forever client's `Interface/AddOns` directory. Create `Interface` and `AddOns` if needed.
4. Confirm this layout:

   ```text
   <Forever client>/Interface/AddOns/ForeverPvP/ForeverPvP.toc
   <Forever client>/Interface/AddOns/ForeverPvP/Engine.lua
   <Forever client>/Interface/AddOns/ForeverPvP/Media/
   <Forever client>/Interface/AddOns/ForeverPvP/StudioDark/
   ```

5. Restart the client. At character selection, select **AddOns** and enable **Forever PvP**.
6. Log in. On a fresh install, follow the highlighted HUD controls through the [eight practice steps](GUIDE.md#first-login) and select **Unlock Forever PvP**. You only need to do this once per account.
7. Click the helmet minimap icon to open the journal. Use `/fpvp minimap` to restore the icon if needed.

Copy the entire addon folder, including all media files. Development files such as `design`, `previews`, and `test.lua` are not required. No other addon is required.

## Updating and saved data

Studio Dark is included in Forever PvP and opens for all characters. The old interface preference is ignored.

Close the client and replace the installed `ForeverPvP` folder with the downloaded version. Leave your client's `WTF` folder intact: it holds saved settings and records. Existing saved records remain compatible with the current version.

If you previously installed `ForeverPvP_Studio` or `ForeverPvP_StudioDark` alongside `ForeverPvP`, move those separate folders out of AddOns. Keep `ForeverPvP/StudioDark` inside the addon. Restart WoW after changing the folder layout.

## Troubleshooting

- **Addon not listed:** check the manifest path above. Do not copy the whole GitHub project folder into AddOns or nest one `ForeverPvP` folder inside another. Restart the client after correcting the layout.
- **Journal icon missing:** enter `/fpvp minimap` to show the icon and restore its default position.
- **Silent pings:** Check Sound Effects in the game and Ping volume under Settings → Ping sounds.
- **Wrong client version:** this project targets Forever 1.60.1; compatibility with other WoW clients is not established.

See the [README](README.md) for gameplay controls and feature details.
