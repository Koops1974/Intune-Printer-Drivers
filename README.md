# Intune Printer Drivers — Universal School Print Driver Package

A self-updating Universal Windows Printer Driver package for schools, deployed with **Microsoft Intune** and built automatically by **GitHub Actions**.

## How it works

```
 School IT installs drivers on any PC          GitHub                          Intune
 ─────────────────────────────────────         ──────────────────────────      ────────────────
 printbrm -e -f school.printerExport  ──upload──▶  "inbox" release asset
                                                    │
                                                    ▼  build.yml (Windows runner)
                                                 Merge-Exports.ps1 imports ALL exports
                                                 and exports ONE merged drivers.printerExport
                                                    │
                                                    ▼
                                                 .intunewin package + detection script
                                                    │
                                                    ▼  sync-intune.yml (Graph API)
                                                 Win32 app content updated  ──────▶  pushed to
                                                 (same app, new version)              all devices
```

- **`catalog/drivers.json`** — the driver list shown on the website.
- **`src/Install.ps1`** — imports the merged export with `PrintBrm` and writes a version marker.
- **`src/Detect.ps1`** — Intune detection method (version-stamped, so a rebuild forces a re-apply).
- **`scripts/Merge-Exports.ps1`** — the merge engine: imports every uploaded export on a clean runner and re-exports one combined `drivers.printerExport`. This is how "add a new copier without losing the others" works.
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
- GitHub release assets have a 2 GB per-file limit; a merged export of ~12 universal drivers typically lands in the tens of MBs.
- Always test a rebuilt package on a few devices before broad Intune assignment.
- Redistribution of vendor drivers is generally permitted for deployment purposes; check each vendor's license.
