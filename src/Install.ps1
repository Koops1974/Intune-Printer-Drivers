$ErrorActionPreference = 'Stop'
$logDir = Join-Path $env:ProgramData 'SchoolPrintDrivers'
New-Item -Force -ItemType Directory -Path $logDir | Out-Null
Start-Transcript -Path (Join-Path $logDir 'install.log') -Force
try {
    $pkg     = Join-Path $PSScriptRoot 'Package'
    $export  = Join-Path $pkg 'drivers.printerExport'
    $version = (Get-Content (Join-Path $pkg 'version.txt') -ErrorAction Stop).Trim()
    $tmp     = Join-Path $env:TEMP 'SchoolPrintDrivers.printerExport'

    Copy-Item $export $tmp -Force
    $brm = Join-Path $env:SystemRoot 'System32\printbrm.exe'
    & $brm -b -f $tmp
    if ($LASTEXITCODE -ne 0) { throw "PrintBrm import failed with exit code $LASTEXITCODE" }

    $key = 'HKLM:\SOFTWARE\SchoolPrintDrivers'
    New-Item -Force -Path $key | Out-Null
    Set-ItemProperty -Path $key -Name Version -Value $version
    Set-ItemProperty -Path $key -Name Installed -Value (Get-Date).ToString('s')

    Write-Host "Installed driver package version $version"
    exit 0
} catch {
    Write-Error $_
    exit 1
} finally {
    Stop-Transcript
}
