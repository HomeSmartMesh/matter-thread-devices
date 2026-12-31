# SPDX-License-Identifier: MIT
# Tests how dongles are recognised, without a dongle and with invented numbers. Windows only:
# powershell -NoProfile -ExecutionPolicy Bypass -File nrf\tests\dongles_test.ps1
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\tools\dongles.ps1')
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
    [pscustomobject]@{ Name = 'USB Serial Device (COM7)'; PNPDeviceID = 'USB\VID_10C4&PID_EA60\0001' })
$seen = @(Get-Dongle)
Test-That 'finds only Nordic devices' ($seen.Count -eq 2)
Test-That 'reads the number of the bootloader' ($seen[0].Ready -and $seen[0].Port -eq 'COM5' -and $seen[0].BootloaderId -eq 'C1A2B3C4D5E6')
Test-That 'reads the running firmware in the order of the Thread sensors' (-not $seen[1].Ready -and $seen[1].ChipId -eq '123456789ABCDEF0')
$script:ports = @([pscustomobject]@{ Name = 'USB Serial Device (COM5)'; PNPDeviceID = 'USB\VID_1915&PID_521F&MI_00\6&1234&0&0000' })
Test-That 'takes the number from the parent device' (@(Get-Dongle)[0].BootloaderId -eq 'C1A2B3C4D5E6')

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
    Save-Dongle $folder $units 'light-aaaa' $one '123456789ABCDEF0'

    $units = @(Get-Unit $folder)
    Test-That 'knows a dongle again without asking' ((Select-Unit $units 'light' $one).Name -eq 'light-aaaa')
    Test-That 'finds a dongle by either number' ((Find-Unit $units ([pscustomobject]@{ BootloaderId = $null; ChipId = '123456789ABCDEF0' })).Name -eq 'light-aaaa')
    Test-That 'gives another dongle only a free identity' ((Select-Unit $units 'light' $two).Name -eq 'light-bbbb')
    $text = [IO.File]::ReadAllText("$folder\README.md")
    Test-That 'writes the chip into the list and keeps the rest' ($text -eq $row.Replace('ro | |', 'ro | 123456789ABCDEF0 |'))

    $script:answers.Enqueue('no')
    Test-That 'stops before turning a light into a button' ((Get-Failure { Select-Unit $units 'button' $one }) -eq 'Nothing flashed.')
    $script:answers.Enqueue('no')
    Test-That 'stops before giving one code to two dongles' ((Get-Failure { Select-Unit $units 'light-aaaa' $two }) -eq 'Nothing flashed.')
    $script:answers.Enqueue('yes')
    Test-That 'turns a light into a button when told to' ((Select-Unit $units 'button' $one).Name -eq 'button-cccc')
    Save-Dongle $folder $units 'button-cccc' $one $null
    $units = @(Get-Unit $folder)
    Test-That 'then frees the light' (-not ($units | Where-Object Name -eq 'light-aaaa').BootloaderId -and ($units | Where-Object Name -eq 'button-cccc').BootloaderId -eq $one)
    Test-That 'also in the list' ([IO.File]::ReadAllText("$folder\README.md") -match 'ro \|  \|' -and [IO.File]::ReadAllText("$folder\README.md") -match "button-cccc\]\(x\) \| \| $one \|")
    Save-Dongle $folder $units 'button-cccc' $one 'FFFFFFFF00000001'
    Save-Dongle $folder @(Get-Unit $folder) 'button-cccc' $one $null
    Test-That 'keeps the second number when an update does not see it' ((@(Get-Unit $folder) | Where-Object Name -eq 'button-cccc').ChipId -eq 'FFFFFFFF00000001')
    Test-That 'says when no identity is free' ((Get-Failure { Select-Unit @(Get-Unit $folder) 'button' $two }) -like 'Every button already belongs*')
    Test-That 'names what exists for an unknown kind' ((Get-Failure { Select-Unit $units 'lamp' $two }) -like "No image for 'lamp'*")
} finally {
    Remove-Item -Recurse -Force $folder
}
if ($script:failed) { "$script:failed failed"; exit 1 }
'All passed'
