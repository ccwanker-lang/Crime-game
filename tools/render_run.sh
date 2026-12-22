#!/bin/sh
# Windowed Godot run that never disturbs the user (CLAUDE.md "Never disturb the user"):
#   sh tools/render_run.sh <args for Godot after "--path .">     e.g. sh tools/render_run.sh -- --perf --port=7778
# 1. Refuses (exit 3) while a game runs: cs2.exe and other known games, or a windowed Godot that is not a test run
#    (no --headless, no --audio-driver Dummy = the user's own game). Queue the run in A.md / B.md then.
# 2. Writes override.cfg (window minimized + no_focus), starts Godot with `start /min /wait`, removes override.cfg.
# 3. Always adds --audio-driver Dummy.
# Output goes to $RENDER_LOG (default screenshots/render_run.log).
cd "$(dirname "$0")/.." || exit 1
GD="C:/Users/alexc/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.6.3-stable_win64_console.exe"
LOG="${RENDER_LOG:-screenshots/render_run.log}"
mkdir -p screenshots

busy=$(powershell.exe -NoProfile -Command '
$games = "cs2","csgo","valorant","VALORANT-Win64-Shipping","FortniteClient-Win64-Shipping","r5apex","GTA5","RocketLeague","Overwatch","dota2","League of Legends","eldenring","steamwebhelper_game_placeholder"
$hit = @()
foreach ($g in $games) { if (Get-Process -Name $g -ErrorAction SilentlyContinue) { $hit += "$g.exe" } }
Get-CimInstance Win32_Process -Filter "Name like ''Godot%''" | ForEach-Object {
  $c = [string]$_.CommandLine
  if ($c -notmatch "--headless" -and $c -notmatch "--audio-driver\s+Dummy") { $hit += "Godot pid $($_.ProcessId) (user game?)" }
}
$hit -join ", "' | tr -d '\r')
if [ -n "$busy" ]; then
	echo "[render_run] NOT started - a game runs: $busy. Queue it as 'wacht op vrije pc' and retry in 10 min."
	exit 3
fi

cat > override.cfg <<'EOF'
[display]

window/size/mode=1
window/size/no_focus=true
EOF
# (start /min /wait: minimized from the first frame, the script waits for Godot to quit)
cmd.exe //c start "\"godot\"" //min //wait "$GD" --audio-driver Dummy --path . "$@" > "$LOG" 2>&1
code=$?
rm -f override.cfg
echo "[render_run] done (exit $code), log: $LOG"
exit $code
