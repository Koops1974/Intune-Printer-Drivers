$ErrorActionPreference = 'Stop'
$brm = Join-Path $env:SystemRoot 'System32\printbrm.exe'

$exports = @(Get-ChildItem -Path 'inbox' -Filter '*.printerExport' -ErrorAction SilentlyContinue)
if ($exports.Count -eq 0) {
    Write-Warning 'No .printerExport files found in inbox/ - package will only contain in-box drivers.'
}

foreach ($e in $exports) {
    Write-Host ("Importing {0} ({1:N1} MB)" -f $e.Name, ($e.Length / 1MB))
    & $brm -b -f $e.FullName
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Import failed for $($e.Name) (exit $LASTEXITCODE) - continuing with remaining exports"
    }
}

New-Item -Force -ItemType Directory -Path 'staging/Package' | Out-Null
$merged = (Join-Path (Resolve-Path 'staging/Package').Path 'drivers.printerExport')
& $brm -e -f $merged
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $merged)) {
    throw "Merged export failed (exit $LASTEXITCODE)"
}

Get-PrinterDriver | Select-Object -ExpandProperty Name | Sort-Object -Unique |
    Set-Content 'staging/Package/manifest.txt'

Write-Host ("Merged export created: {0:N1} MB, {1} drivers" -f `
    ((Get-Item $merged).Length / 1MB), (Get-Content 'staging/Package/manifest.txt').Count)
exit 0
