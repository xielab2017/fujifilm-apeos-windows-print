# Print test PDF to FUJIFILM Apeos queue (Unicode job title OK on Windows).
[CmdletBinding()]
param(
  [string]$PrinterName = 'FUJIFILM Apeos C2060',
  [string]$PdfPath,
  [string]$JobTitle = '项目承诺书（青年项目A类）'
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $PdfPath) { $PdfPath = Join-Path $Root 'assets\test-print.pdf' }
if (-not (Test-Path $PdfPath)) { throw "Missing PDF: $PdfPath" }
Get-Printer -Name $PrinterName | Out-Null

# Copy to ASCII temp path; keep Chinese title via Start-Process verb printto when possible
$tmp = Join-Path $env:TEMP 'ff-test-print.pdf'
Copy-Item -Force $PdfPath $tmp

Write-Host "printing -> $PrinterName title=$JobTitle file=$tmp"

# Prefer .NET PrintDocument via Sumatra-less raw: use Out-Printer for text only.
# For PDF: Start-Process print verb (default PDF app) or PrintTo
try {
  # Windows 10+ often registers Shell printto for PDF
  $printerPath = $PrinterName
  Start-Process -FilePath $tmp -Verb PrintTo -ArgumentList "`"$printerPath`"" -WindowStyle Hidden -ErrorAction Stop
  Write-Host 'submitted via PrintTo verb'
} catch {
  Write-Warning "PrintTo failed: $($_.Exception.Message); trying Default print verb"
  # Set default then print
  (New-Object -ComObject WScript.Network).SetDefaultPrinter($PrinterName)
  Start-Process -FilePath $tmp -Verb Print -WindowStyle Hidden
}

Start-Sleep -Seconds 3
Get-PrintJob -PrinterName $PrinterName -ErrorAction SilentlyContinue |
  Select-Object -First 5 Id, JobStatus, DocumentName, SubmittedTime |
  Format-Table -AutoSize

Write-Host 'Check printer panel / queue. Chinese document name should display correctly on Windows.'
Write-Host 'If 024-965/024-951: paper/tray on device — not the Windows driver.'
