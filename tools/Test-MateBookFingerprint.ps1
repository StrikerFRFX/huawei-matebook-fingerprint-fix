# SPDX-License-Identifier: CC-BY-4.0
# Read-only diagnostic companion to Jack Trickett's MateBook investigation.
[CmdletBinding()]
param([switch]$Json, [string]$ReportPath)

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

function Resolve-OriginalInf {
    param([object[]]$Packages)
    $names = @($Packages | ForEach-Object {
        if ($_.OriginalFileName) { Split-Path -Leaf $_.OriginalFileName }
    } | Sort-Object -Unique)
    if ($names.Count -eq 1) { return $names[0] }
    return $null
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

$isElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$notes = @()
$metadataSource = 'Unavailable'
$model = $null
$bios = $null
$driverService = $null
try { $model = (Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).Model } catch { $notes += 'Model metadata unavailable.' }
try { $bios = (Get-CimInstance Win32_BIOS -ErrorAction Stop).SMBIOSBIOSVersion } catch { $notes += 'BIOS metadata unavailable.' }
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
    try { $driverService = (Get-PnpDeviceProperty -InstanceId $id -KeyName DEVPKEY_Device_Service -ErrorAction Stop).Data } catch { }
    if ($publishedInf -match '^oem\d+\.inf$') {
        if ($isElevated) {
            try {
                $originalInf = Resolve-OriginalInf @(Get-WindowsDriver -Online -Driver $publishedInf -ErrorAction Stop)
                if ($originalInf) { $metadataSource = 'DISM' }
            } catch { $notes += 'DISM driver metadata unavailable.' }
        }
        if (-not $originalInf) {
            try {
                $lines = @(& "$env:windir\System32\pnputil.exe" /enum-drivers 2>$null)
                if ($LASTEXITCODE -eq 0) {
                    $blocks = (($lines -join [Environment]::NewLine) -split '(?:\r?\n)\s*(?:\r?\n)')
                    $matching = @($blocks | Where-Object { $_ -match ('(?im)^\s*Published Name\s*:\s*' + [regex]::Escape($publishedInf) + '\s*$') })
                    if ($matching.Count -eq 1 -and $matching[0] -match '(?im)^\s*Original Name\s*:\s*([^\r\n]+\.inf)\s*$') {
                        $originalInf = $Matches[1].Trim()
                        $metadataSource = 'PnPUtil'
                    }
                }
            } catch { }
        }
        if (-not $originalInf) {
            $notes += 'Original INF could not be resolved. Try elevated Windows PowerShell; PnPUtil fallback requires English output.'
        }
    } elseif ($publishedInf) { $originalInf = $publishedInf; $metadataSource = 'PnP property' }
}

$service = Get-Service -Name WbioSrvc -ErrorAction SilentlyContinue
$assessment = Get-Assessment $controllers.Count $sensors.Count $originalInf $childrenKnown $childCount
$report = [pscustomobject][ordered]@{
    ToolVersion = '1.0.0'
    Elevated = $isElevated
    Model = $model
    BIOS = $bios
    MetadataSource = $metadataSource
    DriverService = $driverService
    Assessment = $assessment
    Recommendation = switch ($assessment) {
        'SensorPresent' { 'Sensor enumerated. Verify Windows Hello separately.' }
        'LikelyMissingSpiDriver' { 'Matches documented symptoms. Verify laptop and hardware IDs before following the manual fix.' }
        'ControllerNotFound' { 'Target controller not detected; do not apply this driver based on this result.' }
        'AmbiguousControllers' { 'Multiple controllers match; inspect manually.' }
        default { 'Insufficient or different evidence; inspect manually.' }
    }
    Notes = @($notes)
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
if ($ReportPath) {
    $report | ConvertTo-Json -Depth 4 | Out-File -LiteralPath $ReportPath -Encoding utf8 -NoClobber -ErrorAction Stop
}
if ($Json) { $report | ConvertTo-Json -Depth 4 } else { $report | Format-List }
