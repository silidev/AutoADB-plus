<#
.SYNOPSIS
    Unit tests for locked-phone detection in check-locked-device.ps1.
#>

$scriptPath = Join-Path $PSScriptRoot '..\check-locked-device.ps1'
. $scriptPath -NoRun

$testFilePath = $PSCommandPath
$testFileName = Split-Path -Leaf $PSCommandPath
$script:failures = 0

function assertEquals {
    param(
        $Expected,
        $Actual,
        [string]$TestName
    )

    if ($Expected -ne $Actual) {
        $script:failures++
        Write-Host "FAIL: $TestName ($testFileName | $testFilePath)" -ForegroundColor Red
        Write-Host "  Expected: '$Expected'" -ForegroundColor Red
        Write-Host "  Actual:   '$Actual'" -ForegroundColor Red
    } else {
        Write-Host "PASS: $TestName" -ForegroundColor Green
    }
}

function Test-UnlockedAdbDeviceReturnsNull {
    $lines = @('List of devices attached', 'R3CX60MD2WW	device', '')
    $result = Get-LockedPhoneHint -AdbDeviceLines $lines -HasAndroidUsbDevice $true
    assertEquals -Expected $null -Actual $result -TestName 'Test-UnlockedAdbDeviceReturnsNull'
}

function Test-UnauthorizedAdbDeviceReturnsHint {
    $lines = @('List of devices attached', 'R3CX60MD2WW	unauthorized', '')
    $result = Get-LockedPhoneHint -AdbDeviceLines $lines -HasAndroidUsbDevice $true
    $expected = '[AutoADB-plus] Phone detected via ADB (unauthorized) - please unlock your phone and accept USB debugging so scrcpy can start.'
    assertEquals -Expected $expected -Actual $result -TestName 'Test-UnauthorizedAdbDeviceReturnsHint'
}

function Test-OfflineAdbDeviceReturnsHint {
    $lines = @('List of devices attached', 'R3CX60MD2WW	offline', '')
    $result = Get-LockedPhoneHint -AdbDeviceLines $lines -HasAndroidUsbDevice $true
    $expected = '[AutoADB-plus] Phone detected via ADB (offline) - please unlock your phone or reconnect USB so scrcpy can start.'
    assertEquals -Expected $expected -Actual $result -TestName 'Test-OfflineAdbDeviceReturnsHint'
}

function Test-UsbWithoutAdbReturnsLockedHint {
    $lines = @('List of devices attached', '')
    $result = Get-LockedPhoneHint -AdbDeviceLines $lines -HasAndroidUsbDevice $true
    $expected = '[AutoADB-plus] Phone detected on USB, but no ADB connection is available - please unlock your phone so scrcpy can start.'
    assertEquals -Expected $expected -Actual $result -TestName 'Test-UsbWithoutAdbReturnsLockedHint'
}

function Test-NoDeviceConnectedReturnsNull {
    $lines = @('List of devices attached', '')
    $result = Get-LockedPhoneHint -AdbDeviceLines $lines -HasAndroidUsbDevice $false
    assertEquals -Expected $null -Actual $result -TestName 'Test-NoDeviceConnectedReturnsNull'
}

Test-UnlockedAdbDeviceReturnsNull
Test-UnauthorizedAdbDeviceReturnsHint
Test-OfflineAdbDeviceReturnsHint
Test-UsbWithoutAdbReturnsLockedHint
Test-NoDeviceConnectedReturnsNull

if ($script:failures -gt 0) {
    exit 1
}
Write-Host "All locked-phone detection tests passed." -ForegroundColor Green
exit 0
