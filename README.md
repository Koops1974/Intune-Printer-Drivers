# Intune Printer Drivers — Universal School Print Driver Package

A self-updating Universal Windows Printer Driver package for schools, deployed with **Microsoft Intune** and built automatically by **GitHub Actions**.

## How it works

```
 School IT installs drivers on any PC          GitHub                          Intune
 ─────────────────────────────────────         ──────────────────────────      ────────────────
 printbrm -e -f schoolname.printerExport  ──upload──▶  exports/ folder (site) or
                                                    "inbox" release (CLI, >100 MB)
                                                    │
                                                    ▼  build.yml
                                                 ALL exports bundled into one
                                                 .intunewin package + detection script
                                                    │
                                                    ▼  sync-intune job (Graph API)
                                                 Win32 app content updated  ──────▶  pushed to
                                                 (same app, new version)              all devices
```

On each device, `Install.ps1` imports every bundled export with `PrintBrm` — that is how "add a new copier without losing the others" works, with no fragile export-merging step.

- **`catalog/drivers.json`** — the driver list shown on the website.
- **`src/Install.ps1`** — imports all bundled exports and writes a version marker.
- **`src/Detect.ps1`** — Intune detection method (version-stamped, so a rebuild forces a re-apply).
- **`site/`** — GitHub Pages frontend: lists drivers, downloads the current `.intunewin`, and accepts new uploads.

## Quick start

1. **Create the base export** — on a reference Windows PC, install the universal drivers for the brands your schools use (HP, Canon, Xerox, Ricoh, Kyocera, KM, Toshiba, Sharp, Lexmark…), then run:
   ```powershell
   printbrm -e -f C:\temp\base.printerExport
   ```
2. **Upload** `base.printerExport` through the website (or attach it to a GitHub release tagged `inbox`) and click **Upload & Rebuild Package**.
3. **Create the Intune Win32 app once** (manual, ~5 minutes) using the published `SchoolPrintDrivers.intunewin` — full instructions in [docs/SETUP.md](docs/SETUP.md).
4. **Configure Intune secrets** in repo Settings → Secrets (see SETUP.md) so future rebuilds sync to Intune automatically.

From then on, any new driver upload rebuilds the package and overwrites the Intune app content — all devices get the new drivers alongside the existing ones.

## Website

Published via GitHub Actions Pages at `https://koops1974.github.io/Intune-Printer-Drivers/`.

## Notes & caveats

- Keep vendor driver binaries out of this repo — only `.printerExport` files (which reference installed drivers) are stored, as release assets.
- `printbrm` exports printers + ports + drivers as one unit — run `scripts/Prepare-ReferencePC.ps1` on the reference PC first to strip existing printers and custom ports, so the export is effectively drivers-only.
- GitHub release assets have a 2 GB per-file limit; a universal-driver export typically lands in the tens of MBs.
- Always test a rebuilt package on a few devices before broad Intune assignment.
- Redistribution of vendor drivers is generally permitted for deployment purposes; check each vendor's license.
