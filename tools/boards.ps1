# SPDX-License-Identifier: MIT
# Recognises boards by the numbers that the maker burnt into each chip. How it works is in doc/codes.md.

function Get-UsbSerial {
    # The serial ports of Nordic and Espressif USB devices, with the serial number that the device reports
    Get-CimInstance Win32_PnPEntity | Where-Object { $_.PNPDeviceID -match '^USB\\VID_(1915|303A)&PID_' -and $_.Name -match '\((COM\d+)\)' } | ForEach-Object {
        $port = [regex]::Match($_.Name, 'COM\d+').Value
        $id = $_.PNPDeviceID
        # With several USB functions the number is at the parent of the port
        if ($id -match '&MI_') { $id = (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_Parent).Data }
        $part = $id -split '\\'
        [pscustomobject]@{ Port = $port; Product = $part[1] -replace '^VID_(....)&PID_(....).*', '$1:$2'; Serial = $part[2] }
    }
}

function Get-Board {
    # Id is the number that a board shows while it is flashed, ChipId the one of our running firmware
    foreach ($usb in Get-UsbSerial) {
        if ($usb.Product -eq '1915:521F') {
            # Bootloader of the dongle: the 12 digits of DEVICEADDR
            $id = $null
            if ($usb.Serial -match '^[0-9A-F]{12}$') { $id = $usb.Serial }
            [pscustomobject]@{ Type = 'nrf'; Port = $usb.Port; Ready = $true; Id = $id; ChipId = $null }
        } elseif ($usb.Product -eq '1915:0000' -and $usb.Serial -match '^([0-9A-F]{8})([0-9A-F]{8})$') {
            # Our firmware on the dongle: the 16 digits of DEVICEID. USB has the two halves swapped, compared to the order that the older Thread sensors send
            [pscustomobject]@{ Type = 'nrf'; Port = $usb.Port; Ready = $false; Id = $null; ChipId = $Matches[2] + $Matches[1] }
        } elseif ($usb.Product -eq '303A:1001') {
            # USB of an Espressif chip, with any firmware: its MAC address. An ESP32-S3 looks the same here, only Get-EspChip tells them apart
            $id = ($usb.Serial -replace '[:-]').ToUpper()
            if ($id -notmatch '^[0-9A-F]{12}$') { $id = $null }
            [pscustomobject]@{ Type = 'esp'; Port = $usb.Port; Ready = $true; Id = $id; ChipId = $id }
        }
    }
}

function Read-EspChip([string]$Text) {
    # Chip type and MAC address from the output of esptool. Throws unless it is an ESP32-C6
    $chip = [regex]::Match($Text, '(?m)^Chip type:\s+(.+?)\s*$').Groups[1].Value
    if (-not $chip) { throw "The board does not answer. Close other programs that use it, or hold its BOOT button while you plug it in. Then try again.`n$Text" }
    if ($chip -notmatch '^ESP32-C6(?!1)') {
        $why = 'This firmware is only for the ESP32-C6.'
        if ($chip -match '^(ESP8266|ESP32(?!-(C5|C6|H|S31|E))\b)') { $why = 'It has no Thread radio, so it cannot become one of these devices.' }
        throw "This board is not an ESP32-C6. Its chip is $chip. $why Nothing flashed. Unplug it and plug it in again to use it."
    }
    $mac = [regex]::Match($Text, '(?m)^BASE MAC:\s+([0-9a-f:]{17})')
    if (-not $mac.Success) { $mac = [regex]::Match($Text, '(?m)^MAC:\s+([0-9a-f:]{17})\s*$') }
    if (-not $mac.Success) { throw "The board does not tell its MAC address.`n$Text" }
    ($mac.Groups[1].Value -replace ':').ToUpper()
}

function Get-Type([string]$Name) {
    # light-c6-3f7a and light-c6 are for the ESP32-C6, light-3f7a and light for the dongle
    if ($Name -match '-c6(-|$)') { 'esp' } else { 'nrf' }
}

function Get-NewCommand([string]$Kind) { "bash $(Get-Type $Kind)/unit.sh new $($Kind -replace '-c6$')" }

function Select-Board($Boards, $Units, [string]$Name, [string]$Port) {
    # The one board to flash
    $ready = @($Boards | Where-Object { $_.Ready -and (-not $Port -or $_.Port -eq $Port) })
    $unit = $Units | Where-Object Name -eq $Name | Select-Object -First 1
    if ($Name -match '-c6$' -or $unit) {
        $ready = @($ready | Where-Object Type -eq (Get-Type $Name))
        $own = @($ready | Where-Object { $_.Id -and $unit -and $unit.Id -eq $_.Id })
        if ($own) { $ready = $own }
    }
    if ($ready.Count -eq 1) { return $ready[0] }
    if ($ready) {
        $names = foreach ($board in $ready) { "$($board.Port) $(if ($known = Find-Unit $Units $board) { $known.Name } elseif ($board.Type -eq 'esp') { 'new ESP board' } else { 'new dongle' })" }
        throw "Found $($ready.Count) boards that can be flashed: $($names -join ', '). Leave only one plugged in, or name its port, such as -Port $($ready[0].Port)."
    }
    # A board with another USB chip does not name its maker. Then the user has to name the port
    if ($Port -and -not ($Boards | Where-Object Port -eq $Port)) { return [pscustomobject]@{ Type = 'esp'; Port = $Port; Ready = $true; Id = $null; ChipId = $null } }
    throw 'Found no board that can be flashed. ESP32-C6: plug it in. Dongle: plug it in and press its reset button, until the red LED fades in and out.'
}

function Get-Unit([string]$Devices) {
    # Every identity with an image, and the board that it was flashed to
    Get-ChildItem $Devices -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'image.hex') } | ForEach-Object {
        $board = $null
        $file = Join-Path $_.FullName 'dongle.json'
        if (Test-Path $file) { $board = Get-Content $file -Raw | ConvertFrom-Json }
        [pscustomobject]@{ Name = $_.Name; Type = Get-Type $_.Name; Kind = $_.Name -replace '-[^-]+$'; Id = $board.bootloader_id; ChipId = $board.chip_id }
    }
}

function Find-Unit($Units, $Board) {
    $Units | Where-Object {
        ($Board.Id -and $_.Id -eq $Board.Id) -or ($Board.ChipId -and $_.ChipId -eq $Board.ChipId)
    } | Select-Object -First 1
}

function Confirm-Change([string]$Question) {
    if ((Read-Host "$Question Type yes to do it") -ne 'yes') { throw 'Nothing flashed.' }
}

function Select-Unit($Units, [string]$Name, [string]$Id, [string]$Type = 'nrf') {
    # Decides which identity goes on the board. Each has its own code, so it never guesses.
    if ($Type -eq 'esp' -and $Name -match '^[a-z]+$') { $Name = "$Name-c6" }
    if ((Get-Type $Name) -ne $Type) { throw "$Name is for the other kind of board. Nothing flashed." }
    $Units = @($Units | Where-Object Type -eq $Type)
    $wanted = @($Units | Where-Object { $_.Name -eq $Name })
    $exact = $wanted.Count -gt 0
    if (-not $exact) { $wanted = @($Units | Where-Object { $_.Kind -eq $Name }) }
    if (-not $wanted) { throw "No image for '$Name'. Ready to flash: $($Units.Name -join ', '). For a new board, run this in Ubuntu: $(Get-NewCommand $Name)" }

    $known = $null
    if ($Id) {
        $known = $Units | Where-Object { $_.Id -eq $Id } | Select-Object -First 1
        if ($known -and $wanted.Name -contains $known.Name) { return $known }
        if (-not $exact) {
            $free = @($wanted | Where-Object { -not $_.Id })
            if (-not $free) { throw "Every $Name already belongs to another board: $($wanted.Name -join ', '). For this one, run this in Ubuntu: $(Get-NewCommand $Name)" }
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
    if ($Id) {
        if ($known) { Confirm-Change "This board is $($known.Name). Turn it into $($unit.Name)?" }
        elseif ($unit.Id) { Confirm-Change "$($unit.Name) belongs to another board. Two boards with one code disturb each other. Move it to this board?" }
    }
    return $unit
}

function Save-Board([string]$Devices, $Units, [string]$Name, [string]$Id, [string]$ChipId) {
    # An identity belongs to one board, and a board has one identity
    $utf8 = New-Object Text.UTF8Encoding $false
    $list = Join-Path $Devices 'README.md'
    $text = $null
    if (Test-Path $list) { $text = [IO.File]::ReadAllText($list) }
    foreach ($unit in $Units) {
        $mine = $unit.Name -eq $Name
        if (-not $mine -and $unit.Id -ne $Id) { continue }
        $file = Join-Path $Devices "$($unit.Name)\dongle.json"
        $cell = ''
        if ($mine) {
            if (-not $ChipId -and $unit.Id -eq $Id) { $ChipId = $unit.ChipId }
            $json = [ordered]@{ bootloader_id = $Id; chip_id = $ChipId; flashed = (Get-Date -Format 'yyyy-MM-dd') } | ConvertTo-Json
            [IO.File]::WriteAllText($file, $json + "`n", $utf8)
            $cell = $Id
            if ($ChipId) { $cell = $ChipId }
        } elseif (Test-Path $file) { Remove-Item $file }
        if ($text) { $text = [regex]::Replace($text, "(?m)^(\| \[$([regex]::Escape($unit.Name))\]\(.*\|)[^|\r\n]*\|[ \t]*(\r?)$", "`$1 $cell |`$2") }
    }
    if ($text) { [IO.File]::WriteAllText($list, $text, $utf8) }
}
