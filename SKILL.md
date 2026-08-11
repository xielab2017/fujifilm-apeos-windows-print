---
name: fujifilm-apeos-windows-print
description: >-
  Installs and configures FUJIFILM Apeos C2060 PCL6 printing on Windows:
  vendor exe/INF driver, LPR or TCP port, Add-Printer, and test PDF. Use when
  setting up Fujifilm/Apeos/富士施乐 C2060 on Windows, installing
  富士施乐C2060打印机驱动.exe, fixing 缺纸 024-965/024-951, or cloning printer
  setup to another Windows PC via agent.
---

# Fujifilm Apeos Windows print setup

Portable skill for **FUJIFILM Apeos C2060** on **Windows 10/11 x64** (PCL 6).

## When to run

User asks to: install 富士施乐/Apeos C2060 on Windows, run `富士施乐C2060打印机驱动.exe`, add network printer by IP, or clone this setup to another Windows machine with the agent.

## Defaults

| Item | Value |
|------|--------|
| IP | `10.16.187.200` |
| Printer name | `FUJIFILM Apeos C2060` |
| Driver | `FF Apeos C2060 PCL 6` (`FFMA4PCLA.INF`) |
| Port | LPR → `lp` (or RAW TCP 9100) |
| Test PDF | `assets/test-print.pdf` |

## Agent workflow (Windows host)

```
- [ ] Confirm running elevated PowerShell (Administrator)
- [ ] Skill present under %USERPROFILE%\.cursor\skills\fujifilm-apeos-windows-print
- [ ] ping PrinterIP
- [ ] .\scripts\Install-ApeosPrinter.ps1 -PrinterIP <IP>
- [ ] Confirm Get-Printer shows driver + port
- [ ] .\scripts\Print-Test.ps1
- [ ] If 缺纸: device trays — see reference.md (do not spam reprints)
```

### 1. Install

```powershell
cd $env:USERPROFILE\.cursor\skills\fujifilm-apeos-windows-print
Set-ExecutionPolicy -Scope Process Bypass -Force
.\scripts\Install-ApeosPrinter.ps1 -PrinterIP 10.16.187.200
# optional:
# .\scripts\Install-ApeosPrinter.ps1 -PrinterIP 10.16.187.200 -PortType RAW -SkipTest
```

Must be **Administrator**. Uses bundled `assets/driver-extracted` (preferred) or extracts `assets/fuji-apeos-c2060-driver.exe` (WinRAR SFX).

### 2. Test print

```powershell
.\scripts\Print-Test.ps1
.\scripts\Print-Test.ps1 -PdfPath D:\docs\file.pdf
```

### 3. Clone to another PC

From Mac/Git:

```bash
git clone git@github.com:xielab2017/fujifilm-apeos-windows-print.git
# or zip via scripts/pack.sh
```

On Windows: place under `%USERPROFILE%\.cursor\skills\fujifilm-apeos-windows-print`, then run install script elevated.

## What it does

1. `pnputil /add-driver` on `FFMA4PCLA.INF` (amd64 PCL6)
2. Enables LPR Port Monitor if needed
3. Creates port `IP_<addr>` (LPR or RAW)
4. `Add-Printer` with driver `FF Apeos C2060 PCL 6`
5. Sets default printer + optional test PDF

## Do not

- Prefer the GUI `Launcher.exe` / `ffcomist.exe` when agent can use the INF path (more automatable).
- Keep reprinting while device reports empty trays (`024-965` / `024-951`).
- Install i386 INF on 64-bit Windows.

## Related

- macOS skill: https://github.com/xielab2017/fujifilm-apeos-mac-print
- Troubleshooting: [reference.md](reference.md)
