# Steam release kit

1. Create a Steamworks partner account (Steam Direct, 100 USD) -> get your App ID and Depot ID.
2. Download SteamCMD (https://developer.valvesoftware.com/wiki/SteamCMD) and the Steamworks SDK.
3. Rename `app_build_APPID.vdf` -> `app_build_<APPID>.vdf`, `depot_build_DEPOTID.vdf` -> `depot_build_<DEPOTID>.vdf`; replace APPID / DEPOTID inside both files.
4. Copy the Windows build (`MrScoops.exe`) into a `steam_content/` folder next to these vdf files.
5. `.\deploy_steam.ps1 -SteamCmd C:\steamcmd\steamcmd.exe -User <your_steam_login>`
6. On Steamworks: set the store page (copy in STORE-PAGE.md), upload capsule images (CAPSULE-ASSETS.md), set the launch option to `MrScoops.exe`.
