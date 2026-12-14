$ErrorActionPreference = 'SilentlyContinue'
# Drivers are intentionally left installed: they may be in use by configured
# printers, and removing shared class drivers can break live queues.
Remove-Item 'HKLM:\SOFTWARE\SchoolPrintDrivers' -Recurse -Force
exit 0
