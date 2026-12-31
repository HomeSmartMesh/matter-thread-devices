# SPDX-License-Identifier: MIT
# Flashes a dongle from Windows. Started by flash.cmd: flash light, or flash light-3f7a when there are several
# The dongle has to be in its bootloader: press the small reset button, and its red LED fades in and out.
param(
    [string]$Name,
    [string]$Port,
    [string]$Devices = $env:MATTER_DEVICES,
    [string]$Nrfutil = 'C:\Projects\sdk\nordic\nrfutil\nrfutil.exe',
    [switch]$PackageOnly
)
$ErrorActionPreference = 'Stop'
trap { Write-Host $_.Exception.Message -ForegroundColor Red; exit 1 }
if (-not $Devices) { $Devices = Join-Path $HOME 'My Drive\Projects\home-automation\matter\devices' }

. (Join-Path $PSScriptRoot 'tools\dongles.ps1')
$units = @(Get-Unit $Devices)
$dongles = @()
if (-not $PackageOnly) { $dongles = @(Get-Dongle) }

if (-not $Name) {
    'Usage: .\flash light, .\flash button, or .\flash with the name of a dongle.'
    'Prepared: ' + $(if ($units) { $units.Name -join ', ' } else { 'none' })
    foreach ($dongle in $dongles) {
        $unit = Find-Unit $units $dongle
        "Plugged in at $($dongle.Port): $(if ($unit) { $unit.Name } else { 'unknown dongle' })$(if ($dongle.Ready) { ', ready to flash' })"
    }
    exit 0
}

$id = $null
if (-not $PackageOnly) {
    $ready = @($dongles | Where-Object { $_.Ready -and (-not $Port -or $_.Port -eq $Port) })
    if ($ready.Count -ne 1) {
        throw "Found $($ready.Count) dongles in the bootloader, need exactly one. Plug it in and press its reset button, until the red LED fades in and out."
    }
    $Port = $ready[0].Port
    $id = $ready[0].BootloaderId
    if (-not $id) { Write-Host 'This dongle does not tell its number, so it cannot be recognised later.' -ForegroundColor Yellow }
}
$Unit = (Select-Unit $units $Name $id).Name
$image = Join-Path $Devices "$Unit\image.hex"
if (-not (Test-Path $Nrfutil)) { throw "nrfutil is missing at $Nrfutil, see SDKS.md" }
$env:NRFUTIL_HOME = Join-Path (Split-Path $Nrfutil) 'home'

"Flashing $Unit"
$package = Join-Path ([IO.Path]::GetTempPath()) "$Unit.zip"
if (Test-Path $package) { Remove-Item $package }
& $Nrfutil nrf5sdk-tools pkg generate --hw-version 52 --sd-req 0x00 --application $image --application-version 1 $package | Out-Null
if ($LASTEXITCODE) { throw 'Packaging failed' }
if ($PackageOnly) { "Packaged as $package"; return }
try {
    & $Nrfutil nrf5sdk-tools dfu usb-serial -pkg $package -p $Port
    if ($LASTEXITCODE) { throw 'Flashing failed. Press the reset button and try again.' }
} finally {
    Remove-Item $package -ErrorAction SilentlyContinue
}
if ($id) {
    # The firmware starts by itself and then shows the second number of the chip
    $before = @($dongles.ChipId)
    $chip = $null
    for ($i = 0; $i -lt 15 -and -not $chip; $i++) {
        Start-Sleep -Seconds 1
        $new = @(Get-Dongle | Where-Object { $_.ChipId -and $before -notcontains $_.ChipId })
        if ($new.Count -eq 1) { $chip = $new[0].ChipId }
    }
    Save-Dongle $Devices $units $Unit $id $chip
}
"$Unit is flashed. Its green LED blinks briefly every second while it waits for pairing."
