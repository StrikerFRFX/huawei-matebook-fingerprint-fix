# Changelog

## 0.2.0 (preview)

- Add elevation status and best-effort non-elevated original INF resolution using English PnPUtil output.
- Query the specific published INF through DISM and deduplicate original filenames.
- Add model, BIOS, driver service, metadata source, recommendations and notes.
- Add optional non-overwriting JSON export.
- Document trusted-download execution policy handling.
- Add three INF resolution regression cases and a Windows CI workflow.
- Hardware validation of this version remains pending.

## 0.1.0

- Initial read-only diagnostic and eight offline assessment cases.
- Verified healthy-system result and JSON serialization on the author's repaired MateBook 13 with Windows PowerShell 5.1.
- Elevated run resolved ialpss2_spi_cnl.inf; non-elevated run did not resolve original INF. Missing-driver detection has not been reproduced on physical hardware.
