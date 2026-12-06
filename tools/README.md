# Diagnostic tool (preview 0.2.0)

Download Test-MateBookFingerprint.ps1 from the tools directory using GitHub's Download raw file control. Review the script before running it. Open Windows PowerShell, navigate to the download directory, and run:

```powershell
.\Test-MateBookFingerprint.ps1
.\Test-MateBookFingerprint.ps1 -Json
```

Administrator rights are optional. Elevated runs prefer DISM metadata; other runs attempt an English-language PnPUtil fallback. Missing metadata is reported explicitly and never treated as evidence of a missing driver.

If a trusted, reviewed download is blocked under RemoteSigned, check Get-ExecutionPolicy -List and use Unblock-File -Path .\Test-MateBookFingerprint.ps1 to remove that file's download marker. This does not change the execution policy; it does not resolve AllSigned restrictions. Follow organisational policies.

Optional JSON file export (will not overwrite an existing file):

```powershell
.\Test-MateBookFingerprint.ps1 -ReportPath .\diagnostic.json
```

The report also includes elevation status, model, BIOS, driver service, metadata source, recommendations and notes.

| Assessment | Meaning |
|---|---|
| ControllerNotFound | Target 8086:02AB controller not detected |
| AmbiguousControllers | More than one matching controller; no diagnosis |
| SensorPresent | Sensor enumerated; does not prove enrolment or sign-in works |
| LikelyMissingSpiDriver | Matching controller, confirmed chipset placeholder INF, no children and no present target sensor |
| Inconclusive | Required driver or child metadata unavailable |
| OtherCauseOrInconclusive | Evidence does not match the documented failure |

No driver installation, registry modification, network calls or security changes are performed. JSON output omits full device instance IDs and serial numbers. Review output before sharing.

Version 0.1.0 was successfully tested on the author's repaired MateBook using Windows PowerShell 5.1, including JSON output and elevated INF identification. Version 0.2.0 awaits hardware validation. The non-elevated fallback is best-effort and has not been verified. The included offline assessment tests are provided for local validation. Report false positives and failures through GitHub Issues. The original manual fix remains the verified procedure.
