$ErrorActionPreference = 'Stop'
$logDir = Join-Path $env:ProgramData 'SchoolPrintDrivers'
New-Item -Force -ItemType Directory -Path $logDir | Out-Null
Start-Transcript -Path (Join-Path $logDir 'install.log') -Force
try {
    $exportsDir = Join-Path $PSScriptRoot 'Package\exports'
    $version    = (Get-Content (Join-Path $PSScriptRoot 'Package\version.txt') -ErrorAction Stop).Trim()
    $brm = @(
        (Join-Path $env:SystemRoot 'System32\spool\tools\PrintBrm.exe'),
        (Join-Path $env:SystemRoot 'System32\printbrm.exe')
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $brm) { throw "PrintBrm.exe not found on this device" }

    $files = @(Get-ChildItem $exportsDir -Filter '*.printerExport')
    if ($files.Count -eq 0) { throw "No .printerExport files found in $exportsDir" }

    $failed = 0
    foreach ($f in $files) {
        Write-Host "Importing $($f.Name)"
        $tmp = Join-Path $env:TEMP ('spd_' + $f.Name)
        Copy-Item $f.FullName $tmp -Force
        & $brm -b -f $tmp 2>&1 | ForEach-Object { Write-Host $_ }
        if ($LASTEXITCODE -ne 0) { Write-Warning "Import failed for $($f.Name) (exit $LASTEXITCODE)"; $failed++ }
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    }
    if ($failed -eq $files.Count) { throw "All $($files.Count) exports failed to import" }

    $key = 'HKLM:\SOFTWARE\SchoolPrintDrivers'
    New-Item -Force -Path $key | Out-Null
    Set-ItemProperty -Path $key -Name Version -Value $version
    Set-ItemProperty -Path $key -Name Installed -Value (Get-Date).ToString('s')

    Write-Host "Installed $($files.Count - $failed)/$($files.Count) driver exports, version $version"
    exit 0
} catch {
    Write-Error $_
    exit 1
} finally {
    Stop-Transcript
}
