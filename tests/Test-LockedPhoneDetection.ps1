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

function Test-AdbHasAnyDeviceMatchesActiveUnauthorizedOffline {
    $active = Test-AdbHasAnyDevice -AdbDeviceLines @('List of devices attached', 'R3CX60MD2WW	device', '')
    assertEquals -Expected $true -Actual $active -TestName 'Test-AdbHasAnyDeviceActive'

    $unauth = Test-AdbHasAnyDevice -AdbDeviceLines @('List of devices attached', 'R3CX60MD2WW	unauthorized', '')
    assertEquals -Expected $true -Actual $unauth -TestName 'Test-AdbHasAnyDeviceUnauthorized'

    $offline = Test-AdbHasAnyDevice -AdbDeviceLines @('List of devices attached', 'R3CX60MD2WW	offline', '')
    assertEquals -Expected $true -Actual $offline -TestName 'Test-AdbHasAnyDeviceOffline'

    $empty = Test-AdbHasAnyDevice -AdbDeviceLines @('List of devices attached', '')
    assertEquals -Expected $false -Actual $empty -TestName 'Test-AdbHasAnyDeviceEmpty'
}

function Test-AndroidPnpOutputDetection {
    $samsung = Test-AndroidPnpOutput -Lines @(
        'Instance ID:                USB\VID_04E8&PID_6860\R3CX60MD2WW',
        'Device Description:         SAMSUNG Mobile USB Composite Device'
    )
    assertEquals -Expected $true -Actual $samsung -TestName 'Test-AndroidPnpOutputSamsungVid'

    $androidDesc = Test-AndroidPnpOutput -Lines @(
        'Instance ID:                USB\VID_1234&PID_5678\0001',
        'Device Description:         Android Composite ADB Interface'
    )
    assertEquals -Expected $true -Actual $androidDesc -TestName 'Test-AndroidPnpOutputAndroidDesc'

    $hub = Test-AndroidPnpOutput -Lines @(
        'Instance ID:                USB\VID_05E3&PID_0610\6&12345678&0&1',
        'Device Description:         Generic USB Hub'
    )
    assertEquals -Expected $false -Actual $hub -TestName 'Test-AndroidPnpOutputGenericHub'
}

Test-UnlockedAdbDeviceReturnsNull
Test-UnauthorizedAdbDeviceReturnsHint
Test-OfflineAdbDeviceReturnsHint
Test-UsbWithoutAdbReturnsLockedHint
Test-NoDeviceConnectedReturnsNull
Test-AdbHasAnyDeviceMatchesActiveUnauthorizedOffline
Test-AndroidPnpOutputDetection

if ($script:failures -gt 0) {
    exit 1
}
Write-Host "All locked-phone detection tests passed." -ForegroundColor Green
exit 0
