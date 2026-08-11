# Fujifilm Apeos Windows print — reference

## Driver package

| Asset | Role |
|-------|------|
| `assets/fuji-apeos-c2060-driver.exe` | Original WinRAR SFX (`Setup=Launcher.exe`, `Silent=2`) |
| `assets/driver-extracted/PCL/amd64/Common/001/FFMA4PCLA.INF` | Pre-extracted amd64 PCL6 INF (agent preferred) |
| `assets/test-print.pdf` | 项目承诺书（青年项目A类） test file |

Driver display name: **`FF Apeos C2060 PCL 6`** (also covers C2560/C3060 in same INF).

Vendor installer silent hint (GUI path): `ffcomist.exe /silent /norestart ModeSilent=1` — skill uses INF + `Add-Printer*` instead.

## Port choice

| Type | Cmdlet | When |
|------|--------|------|
| **LPR** (default) | `Add-PrinterPort -LprHostAddress -LprQueueName lp` | Match Mac LPD; needs LPR Port Monitor feature |
| **RAW** | `Add-PrinterPort -PrinterHostAddress` | TCP 9100 fallback if LPR feature blocked |

## Verify from Windows

```powershell
Test-Connection 10.16.187.200 -Count 2
Get-PrinterDriver | Where-Object Name -like '*Apeos*C2060*'
Get-PrinterPort | Where-Object Name -like 'IP_*'
Get-Printer -Name 'FUJIFILM Apeos C2060' | Format-List *
Get-PrintJob -PrinterName 'FUJIFILM Apeos C2060'
```

## Device paper errors

| Code | Meaning | Action |
|------|---------|--------|
| `024-965` | Tray 1 needed/empty | Load Tray1 A4 or change tray on device |
| `024-951` | Tray 2 needed/empty | Load Tray2 A4 |
| Panel 缺纸 while “ready” | Sensors still empty | Reseat tray, set tray to A4/普通纸/白色 |

Chinese job titles are normally fine on Windows Unicode spooler (unlike Mac LPD UTF-8→GBK mojibake).

## Elevation

Scripts require Administrator. Cursor agent on Windows should re-launch elevated or ask user to approve UAC.

## Uninstall (optional)

```powershell
Remove-Printer -Name 'FUJIFILM Apeos C2060' -ErrorAction SilentlyContinue
Remove-PrinterPort -Name 'IP_10.16.187.200' -ErrorAction SilentlyContinue
# Driver package removal is optional; use pnputil /delete-driver if needed
```
