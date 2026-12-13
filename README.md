<img align="right" width="116" alt="Ocean Duo · 2–5" src="cover.png">

# Ocean Duo · Drink the Ocean (English)

An English version of [Flipperside/OceanDuo](https://github.com/Flipperside/OceanDuo) 2.0 that also raises the limit to **5 players** (the host plus four guests). The installer, co-op menu, in-game messages and upgrade names are all in English.

**Everyone in a session must use this build.** Because of the higher player limit it cannot connect to the original 4-player build. Mixing builds gives a "versions differ" message.

**[Download from the Releases page](../../releases/latest)** · [Full guide](OceanDuo-2.0-EN.txt) · [Original project](https://github.com/Flipperside/OceanDuo)

Unofficial **2–5 player co-op** for Windows. Everyone shares one wallet and gets upgrades immediately. The host keeps the save. **This is experimental and has not been tested in-game.** Back up your saves first.

## Download and install

1. Open the [Releases page](../../releases/latest), expand **Assets** and download **OceanDuo-2.0-EN.zip**. The **Source code** archives and **Code → Download ZIP** don't include the installer. You can also build it yourself (see below).
2. Close the game. Press **Ctrl + J** in your browser, find the ZIP and click **Show in folder**. Open the ZIP → **Extract All** → **Extract**.
3. Open the **extracted folder** and double-click **OceanDuo-Setup.exe**. Windows may show **OceanDuo-Setup** with the file type **Application**.
4. Check the game folder, then click the yellow **Install / update** button. If the folder is missing, right-click the game in Steam → **Manage → Browse local files**. Use **Browse** in the installer to select `DrinkTheOcean.exe` in that folder.

This installer can update or remove versions 1.0–1.4 and the original Russian 2.0 without uninstalling first.

![Four steps from GitHub Assets to the yellow Install button](docs/OceanDuo-EN.png)

*The screenshot is from the original release. Its installer buttons may still be labelled in Russian.*

## Play together

1. **Everyone** installs the mod and launches Drink the Ocean through Steam. Each guest must be friends with the host.
2. **Host** presses **F8 → Steam Friends**, selects a friend and clicks **+ Guest**. Repeat for up to four friends. Pick a slot → **Create world**. Wait for the map to load.
3. **Guests** press **F8 → Steam Friends**, select the host → **Join**. Guests don't need a save slot.

**Save and resume** with **F8 → Save world and quit game**. Next time, the same host adds the friends, picks the same slot and clicks **Continue world**.

**Can't connect?** Each player needs a Steam copy of the game. Add the host as a Steam friend and make sure everyone has matching game and mod versions, and everyone is on this 5-player build. [More about LAN, saves and uninstalling](OceanDuo-2.0-EN.txt).

<details>
<summary>Saves, updates and LAN</summary>

The host's co-op saves are in `%APPDATA%\Godot\app_userdata\Drink the Ocean\OceanDuo\`. When upgrading from 1.x, let the original guest join first to inherit their old position and stomach contents. To remove the mod, close the game and click **Uninstall mod** in the installer. Your saves are kept.

### Game updates

The mod checks the available game functions on every launch. Differences between 0.5.3, 0.5.4 and 0.5.5 are handled. Compatible patches don't require reinstalling. Everyone must use the same game and mod versions. If the game's internals change, a new build may be needed. If the check finds an incompatibility, press F8 to see the reason. If the game won't start, close it and click **Uninstall mod** in the installer.

**LAN** — For a trusted LAN, select **Local Network**. The host chooses their network IPv4 address, starts the world and copies the session code from F8. Guests paste the full code and connect. Keep it private. LAN traffic is authenticated but unencrypted. Do not expose the port to the public internet.

Everyone spends from the same wallet and shares upgrades, quests and ocean progress. Purchases and prestige require no host approval. Only play with people you trust. Movement and stomach contents are individual. Ambient events and effects may differ. The mod suppresses co-op achievement and leaderboard submissions. Solo and co-op save paths are separate.

</details>

<details>
<summary>Compatibility, source and bug reports</summary>

The loader checks game methods at startup and adapts to the shop and chest APIs found in 0.5.3–0.5.5. A compatible Steam patch can work without reinstalling. Changes to behavior or save formats may still break the mod. On a detected mismatch it skips the hooks and reports the reason via F8. To disable manually, rename only the `override.cfg` whose first line identifies Ocean Duo.

Build on Windows with .NET Framework 4.x by running `powershell -NoProfile -File .\build.ps1` from this repository. The build embeds the GDScript files, models and sounds in the installer. The included Python 3 scripts generate the bundled art using the standard library. The mod installs a separate folder and an autoload configuration. No game executable, original game scripts, game assets, saves or Steam credentials are distributed here.

When filing an issue, include the game version, mod version, connection method, host/guest role, number of players and steps to reproduce. Remove names, IDs, addresses, local paths and session codes first. Problems with the mod itself (not the translation) are best reported to the [original project](https://github.com/Flipperside/OceanDuo/issues). This project is independent of the game's developers and Valve.

</details>
