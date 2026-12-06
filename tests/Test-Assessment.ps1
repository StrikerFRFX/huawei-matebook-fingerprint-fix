$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\tools\Test-MateBookFingerprint.ps1')
$cases = @(
    @{ InputArgs = @(0,0,$null,$false,0); Expected = 'ControllerNotFound' }
    @{ InputArgs = @(2,0,$null,$false,0); Expected = 'AmbiguousControllers' }
    @{ InputArgs = @(1,1,'iaLPSS2_SPI_CNL.inf',$true,1); Expected = 'SensorPresent' }
    @{ InputArgs = @(1,0,'cometlakepch-lpsystem.inf',$true,0); Expected = 'LikelyMissingSpiDriver' }
    @{ InputArgs = @(1,0,'cometlakepch-lpsystem.inf',$false,0); Expected = 'Inconclusive' }
    @{ InputArgs = @(1,0,$null,$true,0); Expected = 'Inconclusive' }
    @{ InputArgs = @(1,0,'iaLPSS2_SPI_CNL.inf',$true,0); Expected = 'OtherCauseOrInconclusive' }
    @{ InputArgs = @(1,0,'cometlakepch-lpsystem.inf',$true,1); Expected = 'OtherCauseOrInconclusive' }
)
foreach ($case in $cases) {
    $a = $case.InputArgs
    $actual = Get-Assessment @a
    if ($actual -ne $case.Expected) { throw "Expected $($case.Expected), got $actual" }
}
Write-Output "Passed $($cases.Count) assessment cases."

$duplicate = @(
    [pscustomobject]@{ OriginalFileName = 'C:\Windows\driver\ialpss2_spi_cnl.inf' }
    [pscustomobject]@{ OriginalFileName = 'C:\Windows\driver\IALPSS2_SPI_CNL.inf' }
)
if ((Resolve-OriginalInf $duplicate) -ine 'ialpss2_spi_cnl.inf') { throw 'Duplicate INF resolution failed' }
if (Resolve-OriginalInf @()) { throw 'Empty metadata should remain unresolved' }
$conflicting = @($duplicate[0], [pscustomobject]@{ OriginalFileName = 'C:\Windows\driver\other.inf' })
if (Resolve-OriginalInf $conflicting) { throw 'Conflicting metadata should remain unresolved' }
Write-Output 'Passed 3 additional INF resolution cases.'
