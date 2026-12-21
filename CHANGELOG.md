# Changelog

## 2026-12-21
- Builds now publish a GitHub Release with the ready zip, SHA256,
  BUILD-INFO.txt and full "what is inside" release notes
  (exact LineageOS build, kernel commit, BakaSU version + commit,
  SUSFS version). Untick "Publish a GitHub Release" for test builds.
- Removed the Tuesday automatic schedule; builds are manual only.
- README rewritten: AI-built warning and risk, fork-and-build
  instructions, three-update policy, match-check guide, BakaSU
  version formula, all upstream projects credited.
- LICENSE added (GPL-3.0 for builder scripts/docs; components keep
  their own licenses). SECURITY.md added.
- Audit fixes: builder refuses to build if the LineageOS manifest
  cannot be read (no silent fallback to newest kernel code);
  installer is truly boot-only (no vbmeta patching) and asserts
  Android 17; zip filename includes the kernel commit; finished
  zip contents are verified before upload; plain-language errors
  for wrong commit IDs; one build at a time.

## 2026-12-16
- First proven builds on RMX3471 / LineageOS 24.0-20261214
  (kernel 5.4.302-qgki-g22bfaae83596): plain BakaSU 35309 and
  SUSFS v2.4.0 test build.
- Builder auto-detects the exact kernel commit from the latest
  LineageOS oscar build manifest.
