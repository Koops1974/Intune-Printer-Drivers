#Requires -RunAsAdministrator
$ErrorActionPreference = 'Continue'
$out = if ($args[0]) { $args[0] } else { Join-Path ([Environment]::GetFolderPath('Desktop')) 'school-drivers.printerExport' }

Write-Host "Removing all printer connections..." -ForegroundColor Cyan
Get-Printer | ForEach-Object { Write-Host "  - printer: $($_.Name)"; Remove-Printer -Name $_.Name -Confirm:$false }

Write-Host "Removing non-standard printer ports..." -ForegroundColor Cyan
$std = '^(FILE:|LPT1:|LPT2:|LPT3:|COM1:|COM2:|COM3:|COM4:|PORTPROMPT:|GSPRNT|SHRFAX|NUL:|EmfPort)'
Get-PrinterPort | Where-Object { $_.Name -notmatch $std } | ForEach-Object {
    Write-Host "  - port: $($_.Name)"
    Remove-PrinterPort -Name $_.Name -Confirm:$false -ErrorAction SilentlyContinue
}

Write-Host "Exporting drivers to $out ..." -ForegroundColor Cyan
& (Join-Path $env:SystemRoot 'System32\printbrm.exe') -e -f $out
if ($LASTEXITCODE -eq 0) {
    Write-Host "Done. Remaining drivers:" -ForegroundColor Green
    Get-PrinterDriver | Select-Object Name, DriverVersion | Format-Table -AutoSize
} else {
    Write-Host "PrintBrm export failed (exit $LASTEXITCODE)" -ForegroundColor Red
}
