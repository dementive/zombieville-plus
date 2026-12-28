ZOMBIEVILLE PLUS {version}
A content mod for Zombieville USA 3D

YOU NEED
UE4SS, the mod loader, version 4.0.0 ("experimental" build, tested with 30afe5ff):
https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental-latest
Unpack it into <game folder>\Exodus\Binaries\Win64, so that dwmapi.dll lies next to Exodus-Win64-Shipping.exe.

INSTALL
1. Close the game. Make a copy of your save games: %LOCALAPPDATA%\Exodus\Saved
2. Unpack this zip into the game folder, the one that contains the folder "Exodus". Say yes if Windows asks about merging folders.
3. Start the game.

UPDATE
Unpack the new zip over the old one. Your progress in the mod (progress.lua) is not in the zip and stays.

REMOVE
Delete these two folders and the file:
Exodus\Binaries\Win64\ue4ss\Mods\ZombievillePlus
Exodus\Binaries\Win64\ue4ss\Mods\shared\zcore
Exodus\Binaries\Win64\ue4ss\Mods\shared\zcore.lua
Keep ZombievillePlus\progress.lua if you may come back.

KEYS
F10            settings (also on the pause screen)
Q and R        turn the camera      Ctrl + mouse wheel   zoom      V   next view
G and C        your gadgets
All keys can be changed in the settings.

TO SWITCH PARTS OFF
Settings, page "Packs", from the next start on. Or put a # in front of a line in ZombievillePlus\packs\packs.txt.

THE GAME DOES NOT START?
If the path to the game contains Cyrillic, Chinese or similar letters, move the game to a folder without them. Accents are fine.

SOMETHING BROKE?
Send the file Exodus\Binaries\Win64\ue4ss\UE4SS.log along with what you were doing.
