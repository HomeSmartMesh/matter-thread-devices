# SPDX-License-Identifier: MIT
# Recognises dongles by the numbers that Nordic burnt into each chip. How it works is in doc/codes.md.

function Get-UsbSerial {
    # The serial ports of Nordic USB devices, with the serial number that the device reports
    Get-CimInstance Win32_PnPEntity | Where-Object { $_.PNPDeviceID -like 'USB\VID_1915&PID_*' -and $_.Name -match '\((COM\d+)\)' } | ForEach-Object {
        $port = [regex]::Match($_.Name, 'COM\d+').Value
        $id = $_.PNPDeviceID
        # With several USB functions the number is at the parent of the port
        if ($id -match '&MI_') { $id = (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_Parent).Data }
        $part = $id -split '\\'
        [pscustomobject]@{ Port = $port; Product = [regex]::Match($part[1], 'PID_([0-9A-F]{4})').Groups[1].Value; Serial = $part[2] }
    }
}

function Get-Dongle {
    # Bootloader: the 12 digits of DEVICEADDR. Our running firmware: the 16 digits of DEVICEID.
    foreach ($usb in Get-UsbSerial) {
        if ($usb.Product -eq '521F') {
            $id = $null
            if ($usb.Serial -match '^[0-9A-F]{12}$') { $id = $usb.Serial }
            [pscustomobject]@{ Port = $usb.Port; Ready = $true; BootloaderId = $id; ChipId = $null }
        } elseif ($usb.Product -eq '0000' -and $usb.Serial -match '^([0-9A-F]{8})([0-9A-F]{8})$') {
            # USB has the two halves swapped, compared to the order that the older Thread sensors send
            [pscustomobject]@{ Port = $usb.Port; Ready = $false; BootloaderId = $null; ChipId = $Matches[2] + $Matches[1] }
        }
    }
}

function Get-Unit([string]$Devices) {
    # Every identity with an image, and the dongle that it was flashed to
    Get-ChildItem $Devices -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'image.hex') } | ForEach-Object {
        $dongle = $null
        $file = Join-Path $_.FullName 'dongle.json'
        if (Test-Path $file) { $dongle = Get-Content $file -Raw | ConvertFrom-Json }
        [pscustomobject]@{ Name = $_.Name; Kind = $_.Name -replace '-[^-]+$'; BootloaderId = $dongle.bootloader_id; ChipId = $dongle.chip_id }
    }
}

function Find-Unit($Units, $Dongle) {
    $Units | Where-Object {
        ($Dongle.BootloaderId -and $_.BootloaderId -eq $Dongle.BootloaderId) -or ($Dongle.ChipId -and $_.ChipId -eq $Dongle.ChipId)
    } | Select-Object -First 1
}

function Confirm-Change([string]$Question) {
    if ((Read-Host "$Question Type yes to do it") -ne 'yes') { throw 'Nothing flashed.' }
}

function Select-Unit($Units, [string]$Name, [string]$BootloaderId) {
    # Decides which identity goes on the dongle. Each has its own code, so it never guesses.
    $wanted = @($Units | Where-Object { $_.Name -eq $Name })
    $exact = $wanted.Count -gt 0
    if (-not $exact) { $wanted = @($Units | Where-Object { $_.Kind -eq $Name }) }
    if (-not $wanted) { throw "No image for '$Name'. Ready to flash: $($Units.Name -join ', '). For a new dongle, run this in Ubuntu: bash nrf/unit.sh new light" }

    $known = $null
    if ($BootloaderId) {
        $known = $Units | Where-Object { $_.BootloaderId -eq $BootloaderId } | Select-Object -First 1
        if ($known -and $wanted.Name -contains $known.Name) { return $known }
        if (-not $exact) {
            $free = @($wanted | Where-Object { -not $_.BootloaderId })
            if (-not $free) { throw "Every $Name already belongs to another dongle: $($wanted.Name -join ', '). For this one, run this in Ubuntu: bash nrf/unit.sh new $Name" }
            $wanted = $free
        }
    }
    $unit = $wanted[0]
    if ($wanted.Count -gt 1) {
        Write-Host "There are $($wanted.Count) to choose from. The name is on the label."
        for ($i = 0; $i -lt $wanted.Count; $i++) { Write-Host "  $($i + 1)  $($wanted[$i].Name)" }
        $number = 0
        if (-not [int]::TryParse((Read-Host 'Which one? Number'), [ref]$number) -or $number -lt 1 -or $number -gt $wanted.Count) { throw 'Nothing flashed.' }
        $unit = $wanted[$number - 1]
    }
    if ($BootloaderId) {
        if ($known) { Confirm-Change "This dongle is $($known.Name). Turn it into $($unit.Name)?" }
        elseif ($unit.BootloaderId) { Confirm-Change "$($unit.Name) belongs to another dongle. Two dongles with one code disturb each other. Move it to this dongle?" }
    }
    return $unit
}

function Save-Dongle([string]$Devices, $Units, [string]$Name, [string]$BootloaderId, [string]$ChipId) {
    # An identity belongs to one dongle, and a dongle has one identity
    $utf8 = New-Object Text.UTF8Encoding $false
    $list = Join-Path $Devices 'README.md'
    $text = $null
    if (Test-Path $list) { $text = [IO.File]::ReadAllText($list) }
    foreach ($unit in $Units) {
        $mine = $unit.Name -eq $Name
        if (-not $mine -and $unit.BootloaderId -ne $BootloaderId) { continue }
        $file = Join-Path $Devices "$($unit.Name)\dongle.json"
        $cell = ''
        if ($mine) {
            if (-not $ChipId -and $unit.BootloaderId -eq $BootloaderId) { $ChipId = $unit.ChipId }
            $json = [ordered]@{ bootloader_id = $BootloaderId; chip_id = $ChipId; flashed = (Get-Date -Format 'yyyy-MM-dd') } | ConvertTo-Json
            [IO.File]::WriteAllText($file, $json + "`n", $utf8)
            $cell = $BootloaderId
            if ($ChipId) { $cell = $ChipId }
        } elseif (Test-Path $file) { Remove-Item $file }
        if ($text) { $text = [regex]::Replace($text, "(?m)^(\| \[$([regex]::Escape($unit.Name))\]\(.*\|)[^|\r\n]*\|[ \t]*(\r?)$", "`$1 $cell |`$2") }
    }
    if ($text) { [IO.File]::WriteAllText($list, $text, $utf8) }
}
