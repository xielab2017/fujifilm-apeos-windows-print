# Fujifilm Apeos Windows Print Skill

Cursor Agent skill + installer for **FUJIFILM Apeos C2060** on Windows 10/11 x64.

## Quick install (Admin PowerShell)

```powershell
git clone git@github.com:xielab2017/fujifilm-apeos-windows-print.git `
  $env:USERPROFILE\.cursor\skills\fujifilm-apeos-windows-print

cd $env:USERPROFILE\.cursor\skills\fujifilm-apeos-windows-print
Set-ExecutionPolicy -Scope Process Bypass -Force
.\scripts\Install-ApeosPrinter.ps1 -PrinterIP 10.16.187.200
```

## What you get

- Bundled `fuji-apeos-c2060-driver.exe` (富士施乐 C2060 Windows driver)
- Pre-extracted amd64 **PCL 6** INF for unattended `pnputil` + `Add-Printer`
- LPR (default) or RAW TCP port to the device IP
- Test PDF: 项目承诺书（青年项目A类）

## Docs

- [`SKILL.md`](SKILL.md) — agent instructions  
- [`reference.md`](reference.md) — ports, errors, uninstall  

## macOS sibling

https://github.com/xielab2017/fujifilm-apeos-mac-print
