# Technical analysis

Author: Jack Trickett (StrikerFRFX), 5 December 2026.

## Hardware and firmware

Huawei MateBook 13 (2020), WRTB-WXX9, Core i7-10510U, Comet Lake PCH-LP, BIOS 1.26, Windows 11. Goodix sensor GXFP51A0 on SPI1, PCI 00:1e.3, hardware ID PCI\VEN_8086&DEV_02AB.

## Enumeration chain

1. Firmware declares the sensor at \_SB.PCI0.SPI1.SPBA, with _HID GXFP51A0 and _STA controlling visibility.
2. PCI enumeration discovers the Intel LPSS SPI controller.
3. Intel Serial IO SPI bus driver enumerates its ACPI children.
4. Windows creates ACPI\GXFP51A0\1.
5. Goodix gfspi.inf 1.1.141.40 binds to the sensor.
6. Windows Biometric Service supports Windows Hello.

The failure was at step 3, not the fingerprint function driver.

## Windows diagnostics

No biometric or GXFP device appeared, including hidden/non-present devices. The Goodix INF was already staged. No relevant device reported an error. A rescan, cold boot, BIOS reset and BIOS update did not help. No device installation restrictions were configured.

```powershell
Get-PnpDevice | Where-Object InstanceId -like 'ACPI\GXFP*'
Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Enum\ACPI\GXFP51A0'
pnputil /enum-drivers
```

The registry test was false. The SPI controller's DEVPKEY_Device_BiosDeviceName identified \_SB.PCI0.SPI1.

## Linux cross-check

```sh
for d in /sys/bus/acpi/devices/*; do
  [ "$(cat "$d/hid" 2>/dev/null)" = GXFP51A0 ] && echo "$d status=$(cat "$d/status")"
done
ls /sys/bus/spi/devices/
readlink -f /sys/bus/spi/devices/spi-GXFP51A0:00
```

The sensor reported ACPI status 15 (0x0F) and appeared as spi-GXFP51A0:00 under PCI 00:1e.3 via pxa2xx-spi. It was not a USB device. fprintd did not expose a usable reader in the tested Linux environment.

This established firmware visibility and SPI enumeration, not independent proof of electrical sensor operation. Successful Windows Hello enrolment and sign-in subsequently confirmed functionality.

## ACPI analysis

The firmware tables were dumped and decompiled under Linux:

```sh
sudo acpidump -b
iasl -d dsdt.dat
grep -n 'GXFP\|FISW\|SM01\|SM02' dsdt.dsl
```

The DSDT contains sensor declarations under SPI1 and SPI2. SM01 and SM02 determine which controller declarations exist; FISW controls reported sensor presence. Simplified logic:

```text
If (SM01 != Zero) {
    Scope (_SB.PCI0.SPI1) {
        Device (SPBA) {
            Name (_HID, "GXFP51A0")
            Method (_STA, 0, NotSerialized) {
                If (FISW) { Return (0x0F) }
                Return (Zero)
            }
        }
    }
}
```

Additional read-only firmware-memory investigation under Windows yielded these values on BIOS 1.26:

| Variable | Region offset | Value |
|---|---|---|
| OSYS | GNVS + 0x000 | 0x07DF |
| FISW | GNVS + 0x7F9 | 1 |
| SM00 | PNVA + 0x0ED | 0 |
| SM01 | PNVA + 0x0EE | 1 |
| SM02 | PNVA + 0x0EF | 0 |

These findings supported the conclusion that firmware exposed the sensor beneath SPI1 on Windows as well. Offsets are firmware-specific. This investigation involved a vulnerable kernel driver and temporarily weakened security settings; it is not necessary or recommended for reproducing the fix. The original investigation reports restoring protections and removing the tool afterwards.

## Root cause and resolution

The I2C controllers (02C5 / 02E8 / 02E9) had ialpss2i_i2c_cnl.inf and working ELAN224A touchscreen and ELAN962C touchpad children. SPI1 (02AB) instead used cometlakepch-lpsystem.inf 10.1.27.5, a chipset naming INF rather than a functional bus driver. Its child list was empty. PC Manager reported the chipset package as current.

Installing iaLPSS2_SPI_CNL.inf 30.100.2132.2 from the Microsoft Update Catalog changed the controller to Intel(R) Serial IO SPI Host Controller - 02AB and enumerated ACPI\GXFP51A0\1. The Goodix function driver bound successfully and Windows Hello worked.

The signed driver installation does not require disabling Secure Boot, BitLocker, memory integrity or signature enforcement. See the [README](../README.md) for installation and rollback.

## Limitations

One verified machine. The underlying distribution/packaging gap should be investigated by Huawei; broader prevalence has not been established. Other controller IDs require their own matching drivers.

Licensed under CC BY 4.0.
