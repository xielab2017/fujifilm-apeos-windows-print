#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Install FUJIFILM Apeos C2060 PCL6 driver and add LPR/TCP printer on Windows.

.PARAMETER PrinterIP
  Printer IP address. Default 10.16.187.200

.PARAMETER PrinterName
  Windows printer queue name. Default 'FUJIFILM Apeos C2060'

.PARAMETER PortType
  LPR (default, matches Mac LPD) or RAW (TCP 9100)

.PARAMETER SkipTest
  Skip test PDF print

.EXAMPLE
  .\Install-ApeosPrinter.ps1 -PrinterIP 10.16.187.200
#>
[CmdletBinding()]
param(
  [string]$PrinterIP = $(if ($env:PRINTER_IP) { $env:PRINTER_IP } else { '10.16.187.200' }),
  [string]$PrinterName = $(if ($env:PRINTER_NAME) { $env:PRINTER_NAME } else { 'FUJIFILM Apeos C2060' }),
  [ValidateSet('LPR','RAW')]
  [string]$PortType = $(if ($env:PORT_TYPE) { $env:PORT_TYPE } else { 'LPR' }),
  [switch]$SkipTest
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$DriverExe = Join-Path $Root 'assets\fuji-apeos-c2060-driver.exe'
$InfDir = Join-Path $Root 'assets\driver-extracted\PCL\amd64\Common\001'
$Inf = Join-Path $InfDir 'FFMA4PCLA.INF'
$DriverName = 'FF Apeos C2060 PCL 6'
$PortName = "IP_$PrinterIP"
$TestPdf = Join-Path $Root 'assets\test-print.pdf'

function Assert-Admin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  $p = New-Object Security.Principal.WindowsPrincipal($id)
  if (-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run PowerShell as Administrator (agent: elevate).'
  }
}

function Test-PingHost([string]$ip) {
  if (-not (Test-Connection -ComputerName $ip -Count 2 -Quiet)) {
    Write-Warning "Ping $ip failed — continuing anyway (ICMP may be blocked)."
  } else {
    Write-Host "==> ping $ip OK"
  }
}

function Ensure-InfPresent {
  if (Test-Path $Inf) { return }
  if (-not (Test-Path $DriverExe)) { throw "Missing driver: $DriverExe" }
  $extract = Join-Path $env:TEMP 'ff-apeos-c2060-sfx'
  Write-Host "==> extracting SFX to $extract"
  Remove-Item -Recurse -Force $extract -ErrorAction SilentlyContinue
  New-Item -ItemType Directory -Path $extract | Out-Null
  # WinRAR SFX: silent extract to -d path
  $p = Start-Process -FilePath $DriverExe -ArgumentList @('-s', "-d$extract") -PassThru -Wait
  $cand = Get-ChildItem -Path $extract -Recurse -Filter 'FFMA4PCLA.INF' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match '\\amd64\\' } | Select-Object -First 1
  if (-not $cand) {
    # Fallback: run SFX (may launch GUI) — agent should prefer bundled driver-extracted
    throw "Could not find FFMA4PCLA.INF after extract. Use assets/driver-extracted from the skill pack."
  }
  $script:Inf = $cand.FullName
  $script:InfDir = $cand.DirectoryName
}

function Install-Driver {
  Write-Host "==> pnputil add-driver $Inf"
  & pnputil.exe /add-driver $Inf /install | Write-Host
  $existing = Get-PrinterDriver -Name $DriverName -ErrorAction SilentlyContinue
  if ($existing) {
    Write-Host "==> driver already registered: $DriverName"
    return
  }
  Write-Host "==> Add-PrinterDriver $DriverName"
  try {
    Add-PrinterDriver -Name $DriverName -ErrorAction Stop
  } catch {
    Write-Warning "Add-PrinterDriver failed; trying PrintUI /ia"
    $pui = Start-Process -FilePath "$env:SystemRoot\System32\rundll32.exe" `
      -ArgumentList @('printui.dll,PrintUIEntry', '/ia', '/m', $DriverName, '/h', 'x64', '/v', 'Type 3 - User Mode', '/f', $Inf) `
      -Wait -PassThru
    if ($pui.ExitCode -ne 0) { throw "PrintUI driver install failed (exit $($pui.ExitCode))" }
    Start-Sleep -Seconds 2
    Get-PrinterDriver -Name $DriverName -ErrorAction Stop | Out-Null
  }
}

function Ensure-LprFeature {
  if ($PortType -ne 'LPR') { return }
  $feat = Get-WindowsOptionalFeature -Online -FeatureName 'Printing-Foundation-LPRPortMonitor' -ErrorAction SilentlyContinue
  if ($feat -and $feat.State -ne 'Enabled') {
    Write-Host '==> enabling LPR Port Monitor Windows feature'
    Enable-WindowsOptionalFeature -Online -FeatureName 'Printing-Foundation-LPRPortMonitor' -NoRestart -All | Out-Null
  }
}

function Install-Port {
  $old = Get-PrinterPort -Name $PortName -ErrorAction SilentlyContinue
  if ($old) {
    Write-Host "==> port exists: $PortName"
    return
  }
  if ($PortType -eq 'LPR') {
    Write-Host "==> Add-PrinterPort LPR $PrinterIP"
    Add-PrinterPort -Name $PortName -LprHostAddress $PrinterIP -LprQueueName 'lp' -LprByteCounting
  } else {
    Write-Host "==> Add-PrinterPort RAW/TCP $PrinterIP"
    Add-PrinterPort -Name $PortName -PrinterHostAddress $PrinterIP
  }
}

function Install-PrinterQueue {
  $p = Get-Printer -Name $PrinterName -ErrorAction SilentlyContinue
  if ($p) {
    Write-Host "==> removing existing printer '$PrinterName' to recreate"
    Remove-Printer -Name $PrinterName
  }
  Write-Host "==> Add-Printer '$PrinterName'"
  Add-Printer -Name $PrinterName -DriverName $DriverName -PortName $PortName
  try { Set-Printer -Name $PrinterName -Shared $false } catch {}
  try {
    # Prefer A4 if paper size preference API available
    $null = $PrinterName
  } catch {}
  Write-Host "==> set default printer"
  (New-Object -ComObject WScript.Network).SetDefaultPrinter($PrinterName)
}

function Invoke-TestPrint {
  if ($SkipTest -or $env:SKIP_TEST -eq '1') { return }
  if (-not (Test-Path $TestPdf)) {
    Write-Warning "No test PDF at $TestPdf"
    return
  }
  $testScript = Join-Path $Root 'scripts\Print-Test.ps1'
  & $testScript -PrinterName $PrinterName -PdfPath $TestPdf
}

# --- main ---
Assert-Admin
Write-Host "==> target IP=$PrinterIP name=$PrinterName port=$PortType"
Test-PingHost $PrinterIP
Ensure-InfPresent
Ensure-LprFeature
Install-Driver
Install-Port
Install-PrinterQueue
Get-Printer -Name $PrinterName | Format-List Name, DriverName, PortName, PrinterStatus
Invoke-TestPrint
Write-Host 'done. If device shows 缺纸/024-965/024-951: fix trays on the printer, then reprint.'
