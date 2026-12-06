# Diagnostic tool (preview 0.1.0)

Download Test-MateBookFingerprint.ps1 from the tools directory using GitHub's Download raw file control. Review the script before running it. Open Windows PowerShell as administrator, navigate to the download directory, and run:

```powershell
.\Test-MateBookFingerprint.ps1
.\Test-MateBookFingerprint.ps1 -Json
```

Administrator rights may be necessary to read driver-store metadata. If script execution is blocked, follow your organisation's script policy; do not disable security protections.

| Assessment | Meaning |
|---|---|
| ControllerNotFound | Target 8086:02AB controller not detected |
| AmbiguousControllers | More than one matching controller; no diagnosis |
| SensorPresent | Sensor enumerated; does not prove enrolment or sign-in works |
| LikelyMissingSpiDriver | Matching controller, confirmed chipset placeholder INF, no children and no present target sensor |
| Inconclusive | Required driver or child metadata unavailable |
| OtherCauseOrInconclusive | Evidence does not match the documented failure |

No driver installation, registry modification, network calls or security changes are performed. JSON output omits full device instance IDs and serial numbers. Review output before sharing.

This preview has not been runtime-tested on Windows. The included offline assessment tests are provided for local validation. Report false positives and failures through GitHub Issues. The original manual fix remains the verified procedure.
