#!/bin/bash
# Pack skill zip for USB / other PCs (run on Mac or Git Bash).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$HOME/Desktop/fujifilm-apeos-windows-print.zip}"
cd "$(dirname "$ROOT")"
zip -r "$OUT" "$(basename "$ROOT")" -x '*.DS_Store' -x '*/.git/*'
ls -lh "$OUT"
echo "On Windows: unzip to %USERPROFILE%\\.cursor\\skills\\fujifilm-apeos-windows-print"
echo "Then (Admin PowerShell):"
echo "  .\\scripts\\Install-ApeosPrinter.ps1 -PrinterIP 10.16.187.200"
