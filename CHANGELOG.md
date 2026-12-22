# Changelog

## 1.0.0+1 — unpublished release candidate, 2026-12-22

- Configured local production signing for release APKs and retained development signing for debug builds.
- Consolidated signing exclusions and covered backup suffixes.
- Built and verified universal, arm64-v8a, armeabi-v7a and x86_64 packages. See [release instructions](docs/RELEASE.md) and [verification evidence](docs/TEST_REPORT.md).
- Adopted the permanent package. Android treats com.anirudh.swipecleaner as a separate app from the development installation. Settings and review history do not migrate automatically. Leave the earlier installation intact.
- Prepared disabled website downloads. New phone acceptance is pending.
