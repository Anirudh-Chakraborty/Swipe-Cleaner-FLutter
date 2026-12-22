# Changelog

## 1.0.0+1 — 2026-12-23 IST

- Configured local production signing for release APKs and retained development signing for debug builds.
- Consolidated signing exclusions and covered backup suffixes.
- Built and verified universal, arm64-v8a, armeabi-v7a and x86_64 packages. See [release instructions](docs/RELEASE.md) and [verification evidence](docs/TEST_REPORT.md).
- Adopted the permanent package. Android treats com.anirudh.swipecleaner as a separate app from the development installation. Settings and review history do not migrate automatically. Leave the earlier installation intact.
- Published four signed APKs and SHA256SUMS.txt on GitHub. Verified public downloads and enabled them in the website source.
