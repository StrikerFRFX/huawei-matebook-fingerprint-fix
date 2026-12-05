# SPDX-License-Identifier: CC-BY-4.0
# Read-only diagnostic companion to Jack Trickett's MateBook investigation.
[CmdletBinding()]
param([switch]$Json)

function Get-Assessment {
    param($ControllerCount, $SensorCount, $OriginalInf, $ChildrenKnown, $ChildCount)
    if ($ControllerCount -eq 0) { return 'ControllerNotFound' }
    if ($ControllerCount -ne 1) { return 'AmbiguousControllers' }
    if ($SensorCount -gt 0) { return 'SensorPresent' }
    if (-not $ChildrenKnown -or -not $OriginalInf) { return 'Inconclusive' }
    if ($OriginalInf -ieq 'cometlakepch-lpsystem.inf' -and $ChildCount -eq 0) {
        return 'LikelyMissingSpiDriver'
    }
    return 'OtherCauseOrInconclusive'
}

# Dot-sourcing exposes the assessment function for offline tests.
if ($MyInvocation.InvocationName -eq '.') { return }

try {
    $devices = @(Get-PnpDevice -PresentOnly -ErrorAction Stop)
    $controllers = @($devices | Where-Object InstanceId -like 'PCI\VEN_8086&DEV_02AB*')
    $sensors = @($devices | Where-Object InstanceId -like 'ACPI\GXFP51A0\*')
} catch {
    throw 'Unable to enumerate present PnP devices. Run in Windows PowerShell on Windows.'
}

$originalInf = $null
$publishedInf = $null
$version = $null
$childrenKnown = $false
$childCount = $null
$controllerStatus = $null
if ($controllers.Count -eq 1) {
    $id = $controllers[0].InstanceId
    $controllerStatus = $controllers[0].Status
    try {
        $publishedInf = (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_DriverInfPath -ErrorAction Stop).Data
        $version = (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_DriverVersion -ErrorAction Stop).Data
    } catch { }
    try {
        $children = Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_Children -ErrorAction Stop
        $childrenKnown = $true
        $childCount = @($children.Data | Where-Object { $_ }).Count
    } catch { }
    if ($publishedInf -match '^oem\d+\.inf$') {
        # Read the local INF; do not assume the friendly name identifies the driver.
        try {
            $path = Join-Path (Join-Path $env:windir 'INF') $publishedInf
            $inf = Get-Content -LiteralPath $path -Raw -ErrorAction Stop
            # OEM INF files can retain their original name in a comment, but
            # this is not guaranteed. Prefer Windows driver-store metadata.
            $package = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object Driver -eq $publishedInf)
            if ($package.Count -eq 1) {
                $originalInf = Split-Path -Leaf $package[0].OriginalFileName
            }
        } catch { }
    } elseif ($publishedInf) { $originalInf = $publishedInf }
}

$service = Get-Service -Name WbioSrvc -ErrorAction SilentlyContinue
$assessment = Get-Assessment $controllers.Count $sensors.Count $originalInf $childrenKnown $childCount
$report = [pscustomobject][ordered]@{
    ToolVersion = '0.1.0'
    Assessment = $assessment
    ControllerCount = $controllers.Count
    ControllerStatus = $controllerStatus
    PublishedInf = $publishedInf
    OriginalInf = $originalInf
    DriverVersion = $version
    ChildrenKnown = $childrenKnown
    ChildCount = $childCount
    SensorCount = $sensors.Count
    SensorStatus = @($sensors | ForEach-Object Status)
    BiometricService = if ($service) { [string]$service.Status } else { 'Unavailable' }
}
if ($Json) { $report | ConvertTo-Json -Depth 4 } else { $report | Format-List }
