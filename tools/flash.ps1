# SPDX-License-Identifier: MIT
# Flashes a board from Windows. Started by flash.cmd: flash light, or flash light-3f7a when there are several
# A dongle has to be in its bootloader: press the small reset button, and its red LED fades in and out.
# An ESP32-C6 board only has to be plugged in.
param(
    [string]$Name,
    [string]$Port,
    [string]$Devices = $env:MATTER_DEVICES,
    [string]$Nrfutil = 'C:\Projects\sdk\nordic\nrfutil\nrfutil.exe',
    [string]$Esptool = 'C:\Projects\sdk\espressif\esptool\esptool.exe',
    [switch]$PackageOnly
)
$ErrorActionPreference = 'Stop'
trap { Write-Host $_.Exception.Message -ForegroundColor Red; exit 1 }
if (-not $Devices) { $Devices = Join-Path $HOME 'My Drive\Projects\home-automation\matter\devices' }

. (Join-Path $PSScriptRoot 'boards.ps1')
$units = @(Get-Unit $Devices)
$boards = @()
if (-not $PackageOnly) { $boards = @(Get-Board) }

if (-not $Name) {
    'Usage: .\flash light, .\flash button, or .\flash with the name of a board.'
    'Prepared: ' + $(if ($units) { $units.Name -join ', ' } else { 'none' })
    foreach ($board in $boards) {
        $unit = Find-Unit $units $board
        $what = if ($unit) { $unit.Name } elseif ($board.Type -eq 'esp') { 'unknown ESP board' } else { 'unknown dongle' }
        "Plugged in at $($board.Port): $what$(if ($board.Ready) { ', ready to flash' })"
    }
    exit 0
}

$id = $null
$type = Get-Type $Name
if (-not $PackageOnly) {
    $board = Select-Board $boards $units $Name $Port
    $Port = $board.Port
    $type = $board.Type
    $id = $board.Id
    if ($type -eq 'esp') {
        if (-not (Test-Path $Esptool)) { throw "esptool is missing at $Esptool, see SDKS.md" }
        "Looking at the chip at $Port"
        $id = Read-EspChip ((& $Esptool -p $Port --after no-reset chip-id) -join "`n")
    }
    if (-not $id) { Write-Host 'This dongle does not tell its number, so it cannot be recognised later.' -ForegroundColor Yellow }
}
$Unit = (Select-Unit $units $Name $id $type).Name
$image = Join-Path $Devices "$Unit\image.hex"

if ($type -eq 'esp') {
    if ($PackageOnly) { 'An ESP32-C6 needs no package.'; return }
    "Flashing $Unit"
    # The gaps in the image stay untouched, and with them the pairing of the board
    & $Esptool --chip esp32c6 -p $Port -b 460800 write-flash 0x0 $image
    if ($LASTEXITCODE) { throw 'Flashing failed. Hold the BOOT button while you plug the board in, and try again.' }
    Save-Board $Devices $units $Unit $id $id
    "$Unit is flashed. Its small blue LED blinks briefly every second while it waits for pairing. If it stays dark, press RST."
    return
}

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
    $before = @($boards.ChipId)
    $chip = $null
    for ($i = 0; $i -lt 15 -and -not $chip; $i++) {
        Start-Sleep -Seconds 1
        $new = @(Get-Board | Where-Object { $_.Type -eq 'nrf' -and $_.ChipId -and $before -notcontains $_.ChipId })
        if ($new.Count -eq 1) { $chip = $new[0].ChipId }
    }
    Save-Board $Devices $units $Unit $id $chip
}
"$Unit is flashed. Its green LED blinks briefly every second while it waits for pairing."
