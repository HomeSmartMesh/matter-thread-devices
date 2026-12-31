# SPDX-License-Identifier: MIT
# Tests how boards are recognised, without a board and with invented numbers. Windows only:
# powershell -NoProfile -ExecutionPolicy Bypass -File tests\boards_test.ps1
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\tools\boards.ps1')
$script:failed = 0
function Test-That([string]$What, [bool]$Ok) { if ($Ok) { "ok   $What" } else { $script:failed++; "FAIL $What" } }
function Get-Failure([scriptblock]$Code) { try { & $Code | Out-Null; '' } catch { $_.Exception.Message } }

# What Windows would report
$script:ports = @()
function Get-CimInstance { $script:ports }
function Get-PnpDeviceProperty { [pscustomobject]@{ Data = 'USB\VID_1915&PID_521F\C1A2B3C4D5E6' } }
$script:answers = [Collections.Queue]::new()
function Read-Host { $script:answers.Dequeue() }
function Write-Host { }

$script:ports = @(
    [pscustomobject]@{ Name = 'USB Serial Device (COM5)'; PNPDeviceID = 'USB\VID_1915&PID_521F\C1A2B3C4D5E6' }
    [pscustomobject]@{ Name = 'USB Serial Device (COM6)'; PNPDeviceID = 'USB\VID_1915&PID_0000\9ABCDEF012345678' }
    [pscustomobject]@{ Name = 'USB Serial Device (COM7)'; PNPDeviceID = 'USB\VID_10C4&PID_EA60\0001' }
    [pscustomobject]@{ Name = 'USB Serial Device (COM8)'; PNPDeviceID = 'USB\VID_303A&PID_1001\a0:b1:c2:d3:e4:f5' })
$seen = @(Get-Board)
Test-That 'finds only Nordic and Espressif devices' ($seen.Count -eq 3)
Test-That 'reads the number of the bootloader' ($seen[0].Ready -and $seen[0].Port -eq 'COM5' -and $seen[0].Id -eq 'C1A2B3C4D5E6')
Test-That 'reads the running firmware in the order of the Thread sensors' (-not $seen[1].Ready -and $seen[1].ChipId -eq '123456789ABCDEF0')
Test-That 'reads the MAC address of an Espressif board' ($seen[2].Type -eq 'esp' -and $seen[2].Ready -and $seen[2].Id -eq 'A0B1C2D3E4F5')
$script:ports = @([pscustomobject]@{ Name = 'USB Serial Device (COM5)'; PNPDeviceID = 'USB\VID_1915&PID_521F&MI_00\6&1234&0&0000' })
Test-That 'takes the number from the parent device' (@(Get-Board)[0].Id -eq 'C1A2B3C4D5E6')

$folder = Join-Path ([IO.Path]::GetTempPath()) "dongles-test-$PID"
try {
    foreach ($name in 'light-aaaa', 'light-bbbb', 'button-cccc') {
        New-Item -ItemType Directory "$folder\$name" | Out-Null
        Set-Content "$folder\$name\image.hex" 'x'
    }
    $row = "| Device | Chip |`n| --- | --- |`n| [light-aaaa](light-aaaa/label.svg) | b" + [char]0xFC + "ro | |`n| [light-bbbb](x) | | |`n| [button-cccc](x) | | |`n"
    [IO.File]::WriteAllText("$folder\README.md", $row)
    $one = 'C1A2B3C4D5E6'; $two = 'C00000000002'

    $units = @(Get-Unit $folder)
    $script:answers.Enqueue('1')
    Test-That 'asks between several for a new dongle' ((Select-Unit $units 'light' $one).Name -eq 'light-aaaa')
    Save-Board $folder $units 'light-aaaa' $one '123456789ABCDEF0'

    $units = @(Get-Unit $folder)
    Test-That 'knows a dongle again without asking' ((Select-Unit $units 'light' $one).Name -eq 'light-aaaa')
    Test-That 'finds a dongle by either number' ((Find-Unit $units ([pscustomobject]@{ Id = $null; ChipId = '123456789ABCDEF0' })).Name -eq 'light-aaaa')
    Test-That 'gives another dongle only a free identity' ((Select-Unit $units 'light' $two).Name -eq 'light-bbbb')
    $text = [IO.File]::ReadAllText("$folder\README.md")
    Test-That 'writes the chip into the list and keeps the rest' ($text -eq $row.Replace('ro | |', 'ro | 123456789ABCDEF0 |'))

    $script:answers.Enqueue('no')
    Test-That 'stops before turning a light into a button' ((Get-Failure { Select-Unit $units 'button' $one }) -eq 'Nothing flashed.')
    $script:answers.Enqueue('no')
    Test-That 'stops before giving one code to two dongles' ((Get-Failure { Select-Unit $units 'light-aaaa' $two }) -eq 'Nothing flashed.')
    $script:answers.Enqueue('yes')
    Test-That 'turns a light into a button when told to' ((Select-Unit $units 'button' $one).Name -eq 'button-cccc')
    Save-Board $folder $units 'button-cccc' $one $null
    $units = @(Get-Unit $folder)
    Test-That 'then frees the light' (-not ($units | Where-Object Name -eq 'light-aaaa').Id -and ($units | Where-Object Name -eq 'button-cccc').Id -eq $one)
    Test-That 'also in the list' ([IO.File]::ReadAllText("$folder\README.md") -match 'ro \|  \|' -and [IO.File]::ReadAllText("$folder\README.md") -match "button-cccc\]\(x\) \| \| $one \|")
    Save-Board $folder $units 'button-cccc' $one 'FFFFFFFF00000001'
    Save-Board $folder @(Get-Unit $folder) 'button-cccc' $one $null
    Test-That 'keeps the second number when an update does not see it' ((@(Get-Unit $folder) | Where-Object Name -eq 'button-cccc').ChipId -eq 'FFFFFFFF00000001')
    Test-That 'says when no identity is free' ((Get-Failure { Select-Unit @(Get-Unit $folder) 'button' $two }) -like 'Every button already belongs*')
    Test-That 'names what exists for an unknown kind' ((Get-Failure { Select-Unit $units 'lamp' $two }) -like "No image for 'lamp'*")

    foreach ($name in 'light-c6-dddd', 'button-c6-eeee') {
        New-Item -ItemType Directory "$folder\$name" | Out-Null
        Set-Content "$folder\$name\image.hex" 'x'
    }
    $mac = 'A0B1C2D3E4F5'
    $units = @(Get-Unit $folder)
    Test-That 'takes the C6 light for a C6 board' ((Select-Unit $units 'light' $mac 'esp').Name -eq 'light-c6-dddd')
    Test-That 'also with its full name' ((Select-Unit $units 'light-c6-dddd' $mac 'esp').Name -eq 'light-c6-dddd')
    Test-That 'never puts a dongle image on a C6 board' ((Get-Failure { Select-Unit $units 'light-aaaa' $mac 'esp' }) -like '*other kind of board*')
    Test-That 'never puts a C6 image on a dongle' ((Get-Failure { Select-Unit $units 'light-c6-dddd' $two }) -like '*other kind of board*')
    Test-That 'gives the right command for a missing C6 device' ((Get-Failure { Select-Unit $units 'lamp' $mac 'esp' }) -like '*bash esp/unit.sh new lamp')
    Save-Board $folder $units 'light-c6-dddd' $mac $mac
    $units = @(Get-Unit $folder)
    $c6 = [pscustomobject]@{ Type = 'esp'; Port = 'COM8'; Ready = $true; Id = $mac; ChipId = $mac }
    $c6b = [pscustomobject]@{ Type = 'esp'; Port = 'COM9'; Ready = $true; Id = 'A0B1C2D3E4F6'; ChipId = 'A0B1C2D3E4F6' }
    $nrf = [pscustomobject]@{ Type = 'nrf'; Port = 'COM5'; Ready = $true; Id = $two; ChipId = $null }
    $running = [pscustomobject]@{ Type = 'nrf'; Port = 'COM6'; Ready = $false; Id = $null; ChipId = '123456789ABCDEF0' }
    Test-That 'finds the one board that can be flashed' ((Select-Board @($running, $c6) $units 'light').Port -eq 'COM8')
    Test-That 'does not guess between several' ((Get-Failure { Select-Board @($c6, $nrf) $units 'light' }) -like 'Found 2 boards*COM8 light-c6-dddd, COM5 new dongle*')
    Test-That 'takes the port that is named' ((Select-Board @($c6, $nrf) $units 'light' 'COM5').Port -eq 'COM5')
    Test-That 'finds a named board among several' ((Select-Board @($c6b, $c6, $nrf) $units 'light-c6-dddd').Port -eq 'COM8')
    Test-That 'says when there is none' ((Get-Failure { Select-Board @($running) $units 'light' }) -like 'Found no board*')
    Test-That 'accepts a named port of an unknown USB chip' ((Select-Board @() $units 'light' 'COM3').Type -eq 'esp')
} finally {
    Remove-Item -Recurse -Force $folder
}

# The texts are those of esptool 5.7.0
$text = "esptool v5.7.0`r`nConnected to ESP32-C6 on COM8:`r`nChip type:          {0}`r`nFeatures:           Wi-Fi 6, BT 5 (LE), IEEE802.15.4`r`nBASE MAC:           a0:b1:c2:d3:e4:f5`r`nMAC_EXT:            ff:fe`r`n"
Test-That 'accepts an ESP32-C6' ((Read-EspChip ($text -f 'ESP32-C6FH4 (QFN32) (revision v0.1)')) -eq 'A0B1C2D3E4F5')
Test-That 'refuses an ESP32-S3' ((Get-Failure { Read-EspChip ($text -f 'ESP32-S3 (QFN56) (revision v0.2)') }) -like '*not an ESP32-C6*ESP32-S3*no Thread radio*')
Test-That 'refuses an ESP32-C61' ((Get-Failure { Read-EspChip ($text -f 'ESP32-C61') }) -like '*not an ESP32-C6. Its chip is ESP32-C61.*')
Test-That 'refuses an ESP32-H2, which has Thread' ((Get-Failure { Read-EspChip ($text -f 'ESP32-H2 (revision v0.1)') }) -like '*only for the ESP32-C6*')
Test-That 'says when a board does not answer' ((Get-Failure { Read-EspChip 'A fatal error occurred' }) -like 'The board does not answer*')

if ($script:failed) { "$script:failed failed"; exit 1 }
'All passed'
