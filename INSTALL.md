# Installing PvP Arsenal

PvP Arsenal targets World of Warcraft Forever 1.60.1.

## Download and install

1. Download [PvPArsenal.zip](https://github.com/PatrickGutorski/PG-PvP-Arsenal/releases/latest/download/PvPArsenal.zip).
2. Extract the archive and find the `PGPvPArsenal` folder. It includes the `StudioDark` subfolder.
3. Copy that folder into your Forever client's `Interface/AddOns` directory. Create `Interface` and `AddOns` if needed.
4. Confirm this layout:

   ```text
   <Forever client>/Interface/AddOns/PGPvPArsenal/PGPvPArsenal.toc
   <Forever client>/Interface/AddOns/PGPvPArsenal/Engine.lua
   <Forever client>/Interface/AddOns/PGPvPArsenal/Media/
   <Forever client>/Interface/AddOns/PGPvPArsenal/StudioDark/
   ```

5. Restart the client. At character selection, select **AddOns** and enable **PvP Arsenal**.
6. Log in. On a fresh install, follow the highlighted HUD controls through the [ten practice steps](GUIDE.md#first-login) and select **Unlock PvP Arsenal** or **Edit HUD**. You only need to do this once per account.
7. Click the helmet minimap icon to open the journal. Use `/pvpa minimap` to restore the icon if needed.

Copy the entire addon folder, including all media files. Development files such as `design`, `previews`, and `test.lua` are not required. No other addon is required.

## Updating and saved data

Exit WoW completely. Replace the `PGPvPArsenal` folder in `Interface/AddOns` and leave the `WTF` folder intact to keep your settings and match history.

## Troubleshooting

- **Addon not listed:** check the manifest path above. Do not copy the whole GitHub project folder into AddOns or nest one `PGPvPArsenal` folder inside another. Restart the client after correcting the layout.
- **Journal icon missing:** enter `/pvpa minimap` to show the icon and restore its default position.
- **Silent pings:** Check Sound Effects in the game and Ping volume under Settings → Ping sounds.
- **Wrong client version:** this project targets Forever 1.60.1; compatibility with other WoW clients is not established.

See the [README](README.md) for gameplay controls and feature details.
