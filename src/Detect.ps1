try {
    $expected = (Get-Content (Join-Path $PSScriptRoot 'Package\version.txt') -ErrorAction Stop).Trim()
    $current = (Get-ItemProperty 'HKLM:\SOFTWARE\SchoolPrintDrivers' -ErrorAction Stop).Version
    if ($current -eq $expected) {
        Write-Output "Installed: $current"
        exit 0
    }
    Write-Output "Outdated: $current (expected $expected)"
    exit 1
} catch {
    Write-Output 'Not installed'
    exit 1
}
