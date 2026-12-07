$ErrorActionPreference = 'Stop'

function Invoke-Installer($file, $arguments, $expected = 0) {
    $process = Start-Process -FilePath $file -ArgumentList $arguments -PassThru
    if (!$process.WaitForExit(90000)) {
        Stop-Process -Id $process.Id -Force
        throw "Installer timed out: $file"
    }
    if ($process.ExitCode -ne $expected) {
        throw "Installer returned $($process.ExitCode), expected $expected"
    }
}

$setup = @(Get-ChildItem 'release' -Filter '*.Setup.exe')
if ($setup.Count -ne 1) { throw 'Expected one NSIS installer' }

$legacyInstaller = Join-Path $env:RUNNER_TEMP 'vector-pose-squirrel.exe'
$url = 'https://github.com/bluehexagons/vector-pose/releases/download/v1.0.2/vector-pose-1.0.2.Setup.exe'
Invoke-WebRequest -Uri $url -OutFile $legacyInstaller
$hash = 'e1f44bfaddd1c98428b30808f40205f3852046e6962e5b4b86d47796f01878ce'
if ((Get-FileHash $legacyInstaller -Algorithm SHA256).Hash -ine $hash) {
    throw 'Unexpected legacy installer SHA-256'
}
Invoke-Installer $legacyInstaller '--silent'

$legacyRoot = Join-Path $env:LOCALAPPDATA 'vector_pose'
$legacyUpdater = Join-Path $legacyRoot 'Update.exe'
if (!(Test-Path -LiteralPath $legacyUpdater)) { throw 'The legacy installation did not complete' }
$profile = Join-Path $env:APPDATA 'vector-pose'
New-Item -ItemType Directory -Path $profile -Force | Out-Null
$marker = Join-Path $profile 'migration-test.txt'
Set-Content $marker 'Existing application profile'

Invoke-Installer $setup[0].FullName '/S' 2
Invoke-Installer $legacyUpdater '--uninstall'
Invoke-Installer $setup[0].FullName '/S'
if ((Get-Content -LiteralPath $marker -Raw).Trim() -ne 'Existing application profile') {
    throw 'The desktop update changed the existing profile'
}

$programs = [Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)
$shortcuts = @(Get-ChildItem $programs -Recurse -Filter 'vector-pose.lnk')
if ($shortcuts.Count -ne 1) { throw 'Expected one Vector Pose Start menu shortcut after the update' }
$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($shortcuts[0].FullName)
if ($shortcut.TargetPath.StartsWith($legacyRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'The Start menu shortcut still points to the legacy installation'
}
$app = Start-Process -FilePath $shortcut.TargetPath -PassThru
try {
    for ($i = 0; $i -lt 45 -and !$app.HasExited; $i++) {
        $app.Refresh()
        if ($app.MainWindowHandle) { break }
        Start-Sleep -Seconds 1
    }
    if (!$app.MainWindowHandle) { throw 'The installed Vector Pose did not open' }
} finally {
    if (!$app.HasExited) { $app.CloseMainWindow() | Out-Null }
}
Write-Host 'Verified the legacy upgrade, profile, and installed Start menu launch.'
