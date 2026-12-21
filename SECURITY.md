# Security

This project builds a root kernel. Treat every zip as sensitive:

- Only flash zips built by a repo you trust — ideally your own fork,
  built from code you read. A kernel zip has total control of the
  phone; a malicious one cannot be detected by antivirus apps.
- Verify the SHA256 in the release notes / BUILD-INFO.txt matches
  the zip you downloaded before flashing.
- The workflow downloads only from the official sources listed in
  the README (LineageOS, BakaSU, AnyKernel3, AOSP clang). If a fork
  adds other download sources, do not build from it.
- No secrets are required. The workflow's only write permission is
  publishing a Release in its own repository.
- Built with AI help; see the README warning. Report problems by
  opening an issue with the BUILD-INFO.txt contents and the exact
  LineageOS build on the phone — never post personal data,
  IMEI/serial numbers, or account details.
