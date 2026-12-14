$ErrorActionPreference = 'SilentlyContinue'
$manifest = Join-Path $PSScriptRoot 'Package\manifest.txt'
if (Test-Path $manifest) {
    Get-Content $manifest | ForEach-Object {
        Get-PrinterDriver -Name $_ | Remove-PrinterDriver -Confirm:$false
    }
}
Remove-Item 'HKLM:\SOFTWARE\SchoolPrintDrivers' -Recurse -Force
exit 0
