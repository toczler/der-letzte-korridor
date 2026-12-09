param(
	[string[]]$Level = @("1", "2", "3", "4"),
	[int]$Sekunden = 60,
	[int]$Runde = 12
)

# Runs the smoke test (werkzeuge/rauchtest.gd) without a window for every level
# and shows the measurements and all error lines from the Godot log.
# Set $env:GODOT to the Godot editor executable if "godot" is not on PATH.

$projekt = Join-Path $PSScriptRoot "godot"
$godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
$logordner = Join-Path $env:TEMP "korridor_rauchtest"
New-Item -ItemType Directory -Force $logordner | Out-Null

foreach ($l in $Level) {
	$log = Join-Path $logordner "level$l.log"
	$argumente = @("--headless", "--fixed-fps", "60", "--path", "`"$projekt`"", "-s", "res://werkzeuge/rauchtest.gd", "--log-file", "`"$log`"", "--", "level=$l", "sekunden=$Sekunden", "runde=$Runde")
	$prozess = Start-Process $godot -ArgumentList $argumente -Wait -PassThru -NoNewWindow -RedirectStandardOutput "$log.out" -RedirectStandardError "$log.err"
	$zeilen = Get-Content $log, "$log.err" -ErrorAction SilentlyContinue
	$zeilen | Select-String "RAUCHTEST" | ForEach-Object { $_.Line }
	$fehler = @($zeilen | Select-String "ERROR|Parse Error|Invalid")
	"Level $l finished (exit $($prozess.ExitCode)), error lines: $($fehler.Count)"
	$fehler | Select-Object -First 10 | ForEach-Object { "  " + $_.Line }
}
