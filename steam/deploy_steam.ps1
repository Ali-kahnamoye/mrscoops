# Mr. Scoops - SteamPipe upload helper (Windows, PowerShell)
# 1) Install Steamworks SDK + steamcmd, copy steam_content/MrScoops.exe
# 2) Replace APPID / DEPOTID in the two .vdf files
# 3) Run:  .\deploy_steam.ps1 -SteamCmd "C:\steamcmd\steamcmd.exe" -User your_steam_login
param(
    [string]$SteamCmd = "C:\steamcmd\steamcmd.exe",
    [Parameter(Mandatory=$true)][string]$User,
    [string]$AppBuild = ".\app_build_APPID.vdf"
)
if (-not (Test-Path $SteamCmd)) { Write-Error "steamcmd not found at $SteamCmd - download from https://developer.valvesoftware.com/wiki/SteamCMD"; exit 1 }
& $SteamCmd +login $User +run_app_build "$(Resolve-Path $AppBuild)" +quit
