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

# A kind such as light is enough while there is one of it. Each dongle has its own code, so never guess between several.
$all = @(Get-ChildItem $Devices -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'image.hex') } | ForEach-Object Name)
if (-not $Name) {
    'Usage: .\flash light, .\flash button, or .\flash with the name of a dongle.'
    'Ready to flash: ' + $(if ($all) { $all -join ', ' } else { 'none' })
    exit 1
}
$units = @($all | Where-Object { $_ -eq $Name })
if (-not $units) { $units = @($all | Where-Object { ($_ -replace '-[^-]+$') -eq $Name }) }
if (-not $units) { throw "No image for '$Name'. Ready to flash: $($all -join ', '). For a new dongle, run this in Ubuntu: bash nrf/unit.sh new light" }
$Unit = $units[0]
if ($units.Count -gt 1) {
    "There are $($units.Count) dongles of this kind. The name is on the label."
    for ($i = 0; $i -lt $units.Count; $i++) { "  $($i + 1)  $($units[$i])" }
    $answer = Read-Host 'Which one? Number'
    $number = 0
    if (-not [int]::TryParse($answer, [ref]$number) -or $number -lt 1 -or $number -gt $units.Count) { throw 'Nothing flashed.' }
    $Unit = $units[$number - 1]
}
$image = Join-Path $Devices "$Unit\image.hex"
if (-not (Test-Path $Nrfutil)) { throw "nrfutil is missing at $Nrfutil, see SDKS.md" }
$env:NRFUTIL_HOME = Join-Path (Split-Path $Nrfutil) 'home'

if (-not $Port -and -not $PackageOnly) {
    # USB numbers of the bootloader that every nRF52840 dongle is sold with
    $found = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.PNPDeviceID -like 'USB\VID_1915&PID_521F*' -and $_.Name -match '\((COM\d+)\)' })
    if ($found.Count -ne 1) {
        throw "Found $($found.Count) dongles in the bootloader, need exactly one. Plug it in and press its reset button, until the red LED fades in and out."
    }
    $Port = [regex]::Match($found[0].Name, 'COM\d+').Value
}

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
    Remove-Item $package
}
"$Unit is flashed. Its green LED blinks briefly every second while it waits for pairing."
