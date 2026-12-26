# Runs cases: the page must appear and nothing may be thrown, then a picture with the overflow menu open
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms, System.Drawing
New-Item -ItemType Directory -Force results | Out-Null
$exe = (Get-ChildItem -Recurse -Filter Repro.exe bin/Release | Select-Object -First 1).FullName
$failed = $false

foreach ($case in 'shell-icon-no-text', 'shell-no-icon-no-text', 'navigation-icon-no-text', 'navigation-no-icon-no-text', 'shell-with-text') {
	$log = Join-Path $PWD "results/windows-$case.log"
	$env:REPRO_CASE = $case
	$env:REPRO_LOG = $log
	$app = Start-Process $exe -PassThru

	foreach ($attempt in 1..60) {
		Start-Sleep -Seconds 1
		if ($app.HasExited -or ((Test-Path $log) -and (Select-String -Path $log -SimpleMatch "case=$case ALIVE" -Quiet))) { break }
	}

	$text = if (Test-Path $log) { Get-Content $log -Raw } else { '' }
	$outcome = if (-not $app.HasExited -and $text -match "case=$case ALIVE" -and $text -notmatch 'FIRSTCHANCE|UNHANDLED') { 'ok' } else { 'not ok' }

	if (-not $app.HasExited) {
		$app.Refresh()
		$window = [System.Windows.Automation.AutomationElement]::FromHandle($app.MainWindowHandle)
		$more = $window.FindFirst('Descendants', [System.Windows.Automation.PropertyCondition]::new([System.Windows.Automation.AutomationElement]::AutomationIdProperty, 'MoreButton'))
		if ($more) {
			$more.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
			Start-Sleep -Seconds 2
		}

		$bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
		$picture = [System.Drawing.Bitmap]::new($bounds.Width, $bounds.Height)
		[System.Drawing.Graphics]::FromImage($picture).CopyFromScreen(0, 0, 0, 0, $picture.Size)
		$picture.Save((Join-Path $PWD "results/windows-$case.png"))
		Stop-Process -Id $app.Id -Force
	}

	"RESULT windows case=$case outcome=$outcome expected=ok" | Tee-Object -FilePath results/windows-results.txt -Append
	if ($outcome -ne 'ok') { $failed = $true }
}

if ($failed) { exit 1 }
