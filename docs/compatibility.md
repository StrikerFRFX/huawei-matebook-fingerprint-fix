# Compatibility and verification

This register distinguishes observed results from hypotheses. A matching controller ID alone does not establish compatibility with an entire laptop model.

| Model | BIOS | OS | SPI controller | Sensor | Driver | Result | Evidence |
|---|---|---|---|---|---|---|---|
| Huawei MateBook 13 (2020), WRTB-WXX9, i7-10510U | 1.26 | Windows 11 | 8086:02AB | GXFP51A0 | 30.100.2132.2 | Working enrolment and sign-in | [Author's investigation](technical-analysis.md), 2026-12-05 |

Independent confirmations: none recorded yet. Other MateBook and Comet Lake configurations remain unverified.

## Reporting a result

Use the [issue forms](https://github.com/StrikerFRFX/huawei-matebook-fingerprint-fix/issues/new/choose). Include model, BIOS, Windows build, controller hardware ID, sensor ID, old/new INF versions, and whether enrolment and sign-in succeeded. Redact personal identifiers. Do not install unmatched drivers.
