# Huawei MateBook fingerprint reader fix

[![Diagnostic tests](https://github.com/StrikerFRFX/huawei-matebook-fingerprint-fix/actions/workflows/diagnostic-tests.yml/badge.svg)](https://github.com/StrikerFRFX/huawei-matebook-fingerprint-fix/actions/workflows/diagnostic-tests.yml)

**Author: Jack Trickett (StrikerFRFX)** — 5 December 2026

Verified on the Huawei MateBook 13 (2020), WRTB-WXX9, Intel Core i7-10510U, BIOS 1.26, Windows 11.

## Quick links

[Fix](#fix) · [Diagnose](#diagnose) · [Technical analysis](docs/technical-analysis.md) · [Compatibility](docs/compatibility.md) · [Report a result](https://github.com/StrikerFRFX/huawei-matebook-fingerprint-fix/issues/new/choose)

## Symptoms

Missing Windows Hello fingerprint option and Biometric devices category, despite the Goodix driver being installed and Huawei PC Manager reporting current drivers.

## Root cause

The SPI controller `PCI\VEN_8086&DEV_02AB` was bound to the chipset placeholder `cometlakepch-lpsystem.inf` 10.1.27.5 rather than a functional SPI bus driver. Windows never enumerated the Goodix sensor `ACPI\GXFP51A0`, leaving `gfspi.inf` 1.1.141.40 without a device to bind to.

## Automated diagnostic (v1.0.0)

A read-only [PowerShell diagnostic tool](tools/README.md) is available for testing. Version 0.1.0 was tested successfully on the author's repaired MateBook under Windows PowerShell 5.1. Version 0.2.0 passed elevated and non-elevated hardware checks and all 11 offline CI tests; v1.0.0 promotes that implementation with a version-string change. Physical validation remains limited to the author's repaired machine. See the [changelog](CHANGELOG.md). The manual fix remains the verified procedure.

## Diagnose

```powershell
Get-PnpDevice -PresentOnly | Where-Object InstanceId -like 'PCI\VEN_8086&DEV_02AB*' | ForEach-Object {
  Get-PnpDeviceProperty -InstanceId $_.InstanceId -KeyName DEVPKEY_Device_FriendlyName, DEVPKEY_Device_DriverInfPath, DEVPKEY_Device_DriverVersion, DEVPKEY_Device_Children | Select-Object KeyName, Data
}
Get-PnpDevice | Where-Object InstanceId -like 'ACPI\GXFP*'
pnputil /enum-drivers
```

If the controller is Intel(R) LPSS: SPI #1, has no children and uses the chipset INF, this fix may apply. If the controller already has a Goodix child, investigate the fingerprint driver instead.

## Fix

1. Search the [Microsoft Update Catalog](https://www.catalog.update.microsoft.com/Search.aspx?q=VEN_8086%26DEV_02AB) for `VEN_8086&DEV_02AB`.
2. Download **Intel Corporation - System - 30.100.2132.2** (approximately 210 KB CAB in the tested case).
3. In administrator PowerShell, extract the package (substitute your actual CAB path):

```powershell
New-Item -ItemType Directory -Force C:\Temp\spi_drv
C:\Windows\System32\expand.exe -F:* 'C:\path\downloaded.cab' C:\Temp\spi_drv
Select-String -Path C:\Temp\spi_drv\iaLPSS2_SPI_CNL.inf -Pattern '02AB|DriverVer'
```

4. Verify the INF covers `PCI\VEN_8086&DEV_02AB` and version 30.100.2132.2. Do not install on mismatched hardware.

```powershell
pnputil /add-driver C:\Temp\spi_drv\iaLPSS2_SPI_CNL.inf /install
```

5. Restart and enrol a fingerprint under Settings → Accounts → Sign-in options (a PIN must already be set).

The signed driver fix requires no BIOS changes, registry edits or disabling security protections.

## Verify and troubleshoot

The controller should now be Intel(R) Serial IO SPI Host Controller - 02AB with child `ACPI\GXFP51A0\1`. Check Device Manager and test Windows Hello. If the child appears but the biometric device does not, investigate the Huawei Goodix driver. Check the Windows Biometric Service if Hello remains unavailable. To undo, use the SPI controller's Driver → Roll Back Driver option in Device Manager.

## Scope

Verified on the configuration above only. Other models may require different packages. Independent investigation, not an official Huawei advisory. No driver binaries are distributed.

Documentation: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), Jack Trickett.

## Documentation and community

- [Detailed technical analysis](docs/technical-analysis.md) — Windows, Linux and ACPI findings.
- [Compatibility register](docs/compatibility.md) — verified hardware and independent confirmations.
- [Report a successful fix or troubleshooting issue](https://github.com/StrikerFRFX/huawei-matebook-fingerprint-fix/issues/new/choose).
- [Contribution guidance](CONTRIBUTING.md).
- [Community announcement on Reddit](https://www.reddit.com/r/Huawei/comments/1ydv54b/solved_matebook_13_2020_missing_fingerprint/).

## Resolution evidence

On the author's machine, Device Manager showed the Goodix Fingerprint SPI Device on Intel(R) Serial IO SPI Host Controller - 02AB with status 'This device is working properly'. Windows Hello fingerprint enrolment and sign-in were restored. See the technical analysis for the diagnostic chain. Huawei and Microsoft reports have been submitted by the author; no vendor acknowledgement or independent confirmation is claimed yet.
