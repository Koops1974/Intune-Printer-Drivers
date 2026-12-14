#Requires -RunAsAdministrator
$ErrorActionPreference = 'Continue'
$out = if ($args[0]) { $args[0] } else { 'C:\temp\schoolname.printerExport' }
New-Item -Path 'C:\temp' -ItemType Directory -Force | Out-Null

$brm = @(
    (Join-Path $env:SystemRoot 'System32\spool\tools\PrintBrm.exe'),
    (Join-Path $env:SystemRoot 'System32\printbrm.exe')
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $brm) { throw "PrintBrm.exe not found on this device" }

Write-Host "Removing all printer connections..." -ForegroundColor Cyan
Get-Printer | ForEach-Object { Write-Host "  - printer: $($_.Name)"; Remove-Printer -Name $_.Name -Confirm:$false }

Write-Host "Removing non-standard printer ports..." -ForegroundColor Cyan
$std = '^(FILE:|LPT1:|LPT2:|LPT3:|COM1:|COM2:|COM3:|COM4:|PORTPROMPT:|GSPRNT|SHRFAX|NUL:|EmfPort)'
Get-PrinterPort | Where-Object { $_.Name -notmatch $std } | ForEach-Object {
    Write-Host "  - port: $($_.Name)"
    Remove-PrinterPort -Name $_.Name -Confirm:$false -ErrorAction SilentlyContinue
}

Write-Host "Exporting drivers to $out ..." -ForegroundColor Cyan
& $brm -e -f $out
if ($LASTEXITCODE -eq 0) {
    Write-Host "Done. Remaining drivers:" -ForegroundColor Green
    Get-PrinterDriver | Select-Object Name, DriverVersion | Format-Table -AutoSize
} else {
    Write-Host "PrintBrm export failed (exit $LASTEXITCODE)" -ForegroundColor Red
}
