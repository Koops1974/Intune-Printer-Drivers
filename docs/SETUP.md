# Setup Guide

## 1. Enable GitHub Pages

Repo **Settings → Pages → Build source: GitHub Actions**. The `GitHub Pages` workflow deploys `site/` on every push to `main`.

## 2. Create the base driver export

On a reference Windows 10/11 PC (admin):

1. Download and install the **universal drivers** for every brand the schools use:
   HP Universal Print Driver, Canon Generic Plus UFR II, Xerox Universal, Ricoh PCL6, Kyocera Universal, Konica Minolta Universal, Toshiba Universal, Sharp PCL6, Lexmark Universal, Brother, Epson.
   **Do not add any printers** — only the drivers should be present (printer connections would be recreated on every device).
2. Export **drivers only** — `printbrm` always captures printers, ports and drivers together, so use the helper
   script (elevated PowerShell). It removes all printer connections and non-standard ports, exports to
   `C:\temp\schoolname.printerExport`, and lists the remaining drivers:
   ```powershell
   iex (irm https://raw.githubusercontent.com/Koops1974/Intune-Printer-Drivers/main/scripts/Prepare-ReferencePC.ps1)
   ```
   Under the hood it runs:
   ```powershell
   New-Item -Path "C:\temp" -ItemType Directory -Force
   C:\Windows\System32\spool\tools\PrintBrm.exe -e -f C:\temp\schoolname.printerExport
   ```
   Note: `-e` = **export**; `-b` = **import**, which is what `Install.ps1` runs on every managed PC.
   The standard in-box ports still referenced by the export are no-ops on import.
3. Upload it via the website (committed to `exports/`), or for large files attach it to the `inbox` release:
   ```powershell
   gh release upload inbox C:\temp\schoolname.printerExport --clobber
   ```
   (The `inbox` release already exists in this repo — just add the asset.)

## 3. Run the first build

Actions → **Build Intune Package** → Run workflow. It downloads all `inbox` assets and publishes a `package-latest` release containing:

- `SchoolPrintDrivers.intunewin` — for Intune; bundles every export, and `Install.ps1` imports them one by one on each device

## 4. Create the Win32 app in Intune (once)

Intune portal → **Apps → Windows → Add → App package (Win32)**, upload the `.intunewin`, then set:

| Field | Value |
|---|---|
| Install command | `powershell.exe -n -noni -ep bypass -file Install.ps1` |
| Uninstall command | `powershell.exe -n -noni -ep bypass -file Uninstall.ps1` |
| Install behavior | System |
| Device restart | No |
| OS minimum | Windows 10 21H2 x64 |
| Detection method | **Manually confirm detection script succeeds** → `Detect.ps1` |

Copy the app's **Application ID** (from the URL, `.../intune/app/Windows/MicrosoftWin32App/configuration/<GUID>`) — you need it for the secret below.

## 5. App registration for Intune sync

Entra ID → App registrations → New:

1. Name: `github-actions-intune-printers`, single-tenant.
2. **API permissions** → add application permission `DeviceManagementApps.ReadWrite.All` → grant admin consent.
3. Certificates & secrets → new client secret.

Repo **Settings → Secrets and variables → Actions**, add:

| Secret | Value |
|---|---|
| `INTUNE_TENANT_ID` | your tenant GUID |
| `INTUNE_CLIENT_ID` | app registration ID |
| `INTUNE_CLIENT_SECRET` | the client secret |
| `INTUNE_APP_ID` | the Intune Win32 app GUID from step 4 |

## 6. Day-to-day flow

1. School buys new copiers → IT installs the universal driver on any PC.
2. `printbrm -e -f newschool.printerExport` → upload on the website.
3. Actions rebuilds the package (now including your export) and **overwrites the Intune app content automatically** (sync-intune job). A standalone **Sync to Intune** workflow also exists for manual re-syncs.
4. Intune re-detects (version changed) and re-applies to all assigned devices.

## Token scope for website uploads

The browser upload uses a classic PAT with `repo` + `workflow` scopes (or fine-grained: Contents:write + Actions:write on this repo). It never leaves the browser; only `api.github.com` / `uploads.github.com` receive it. For stricter setups, remove the form and have IT upload release assets directly on GitHub.
