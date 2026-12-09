param(
	[string[]]$Level = @("1", "2", "3", "4"),
	[int]$Laeufe = 2,
	[int]$MaxWelle = 80,
	[int]$Parallel = 4
)

# Balance test with the real game: plays every build plan on every map several times
# (werkzeuge/balance_test.gd), several Godot processes in parallel, and then writes
# export\balance_report.md (werkzeuge/balance_bericht.gd).
# Set $env:GODOT to the Godot editor executable if "godot" is not on PATH.

$projekt = Join-Path $PSScriptRoot "godot"
$godot = if ($env:GODOT) { $env:GODOT } else { "godot" }
$ordner = Join-Path $env:TEMP ("korridor_balance\" + (Get-Date -Format "yyyy-MM-dd_HH-mm-ss"))
$bericht = Join-Path $PSScriptRoot "export\balance_report.md"
New-Item -ItemType Directory -Force (Split-Path $bericht) | Out-Null
New-Item -ItemType Directory -Force $ordner | Out-Null

$bodenplaene = @("ausgewogen", "nur_mg", "nur_scharfschuetze", "praezision", "sprengkraft")
$plaene = @{
	"1" = $bodenplaene
	"2" = $bodenplaene + @("branddruck")
	"3" = @("luft_ausgewogen", "nur_flakpanzer", "nur_raketenwerfer", "nur_abwehrdrohne")
	"4" = $bodenplaene + @("branddruck")
}

$auftraege = New-Object System.Collections.Queue
foreach ($l in $Level) {
	foreach ($plan in $plaene[$l]) {
		for ($s = 1; $s -le $Laeufe; $s++) {
			$auftraege.Enqueue(@{ Level = $l; Plan = $plan; Seed = $s })
		}
	}
}
$gesamt = $auftraege.Count
"$gesamt runs, up to $Parallel at a time, wave limit $MaxWelle. Intermediate results: $ordner"

$laufend = @()
$fertig = 0
$start = Get-Date
while ($auftraege.Count -gt 0 -or $laufend.Count -gt 0) {
	while ($auftraege.Count -gt 0 -and $laufend.Count -lt $Parallel) {
		$a = $auftraege.Dequeue()
		$name = "L$($a.Level)_$($a.Plan)_s$($a.Seed)"
		$datei = (Join-Path $ordner "$name.json").Replace("\", "/")
		$argumente = @("--headless", "--fixed-fps", "60", "--path", "`"$projekt`"", "-s", "res://werkzeuge/balance_test.gd", "--",
			"level=$($a.Level)", "plan=$($a.Plan)", "seed=$($a.Seed)", "maxwelle=$MaxWelle", "`"datei=$datei`"")
		$prozess = Start-Process $godot -ArgumentList $argumente -PassThru -WindowStyle Hidden `
			-RedirectStandardOutput (Join-Path $ordner "$name.out") -RedirectStandardError (Join-Path $ordner "$name.err")
		$laufend += @{ Prozess = $prozess; Name = $name; Datei = $datei }
	}
	Start-Sleep -Seconds 2
	$nochLaufend = @()
	foreach ($l in $laufend) {
		if ($l.Prozess.HasExited) {
			$fertig++
			$zeile = Get-Content (Join-Path $ordner "$($l.Name).out") -ErrorAction SilentlyContinue | Select-String "BALANCE" | Select-Object -Last 1
			$minuten = [math]::Round(((Get-Date) - $start).TotalMinutes, 1)
			"[$fertig/$gesamt, $minuten min] " + $(if ($zeile) { $zeile.Line } else { "$($l.Name): no result" })
		} else {
			$nochLaufend += $l
		}
	}
	$laufend = $nochLaufend
}

$fehler = Get-ChildItem $ordner -Filter "*.err" | ForEach-Object { Get-Content $_.FullName } | Select-String "SCRIPT ERROR|Parse Error"
"Error lines in all runs: $(@($fehler).Count)"
$fehler | Select-Object -First 5 | ForEach-Object { "  " + $_.Line }

$argumente = @("--headless", "--path", "`"$projekt`"", "-s", "res://werkzeuge/balance_bericht.gd", "--",
	"`"ordner=$($ordner.Replace('\', '/'))`"", "`"datei=$($bericht.Replace('\', '/'))`"")
Start-Process $godot -ArgumentList $argumente -Wait -NoNewWindow -RedirectStandardOutput (Join-Path $ordner "bericht.out") -RedirectStandardError (Join-Path $ordner "bericht.err")
Get-Content (Join-Path $ordner "bericht.out") | Select-String "BERICHT" | ForEach-Object { $_.Line }
