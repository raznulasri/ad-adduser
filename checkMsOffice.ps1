<#
.SYNOPSIS
    Mengesan pemasangan Microsoft Office Click-to-Run (C2R) sahaja.
#>

$c2rConfigPath = "HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration"

if (-not (Test-Path $c2rConfigPath)) {
    Write-Host "Tiada pemasangan Microsoft Office Click-to-Run ditemui pada PC ini." -ForegroundColor Yellow
    return
}

# 1. Baca konfigurasi utama Click-to-Run
$config = Get-ItemProperty -Path $c2rConfigPath

Write-Host "`n=== KONFIGURASI CLICK-TO-RUN DIKESAN ===" -ForegroundColor Cyan
[PSCustomObject]@{
    ProductReleaseIds = $config.ProductReleaseIds
    Version           = $config.VersionToReport
    Platform          = $config.Platform
    Culture           = $config.ClientCulture
    InstallPath       = $config.InstallationPath
} | Format-List

# 2. Dapatkan senarai produk C2R berdaftar dan command uninstall masing-masing
$regPaths = @(
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
)

$c2rProducts = Get-ItemProperty -Path $regPaths -ErrorAction SilentlyContinue |
    Where-Object { $_.UninstallString -match "OfficeClickToRun\.exe|OfficeC2RClient\.exe" } |
    ForEach-Object {
        if ($_.UninstallString -match '^"([^"]+)"\s*(.*)$') {
            $exe  = $matches[1]
            $args = $matches[2]
        }
        else {
            $parts = $_.UninstallString -split '\s+', 2
            $exe   = $parts[0].Trim('"')
            $args  = if ($parts.Count -gt 1) { $parts[1] } else { "" }
        }

        [PSCustomObject]@{
            DisplayName    = $_.DisplayName
            DisplayVersion = $_.DisplayVersion
            UninstallExe   = $exe
            UninstallArgs  = ($args -replace 'scenario=\w+', 'scenario=uninstall')
        }
    }

Write-Host "=== PRODUK CLICK-TO-RUN & ARAHAN UNINSTALL ===" -ForegroundColor Green
$c2rProducts | Format-Table -AutoSize -Wrap DisplayName, DisplayVersion
$c2rProducts | Format-List DisplayName, UninstallExe, UninstallArgs