# Release candidate verification · 2026-12-22

Phase 7.2 production rebuild. No publication. [Build and phone checklist](RELEASE.md).

## Automated results

- flutter analyze passed with no issues. flutter test passed 32/32 unchanged. git diff --check passed.
- Both release commands succeeded. SDK Build Tools 36.0.0 apksigner verified one v2 signer per APK. The permanent keystore alias's public certificate SHA-256 was 6d4dfaefc1c7ffaabb2d095b95a9e3804ee5157a552a12db607c300f241f3c27, matching all four. The existing debug APK had a different certificate.
- aapt and ZIP inspection confirmed Swipe Cleaner, com.anirudh.swipecleaner, 1.0.0 (1), minimum API 24 (Android 7.0), target and compile API 36 (Android 16). Universal contains all three listed ABIs. Each split contains only its named ABI.
- Both local signing inputs had 0600 permissions. No tracked signing files or embedded credentials found in targeted checks. Negative credential tests were not run.

## Files in build/app/outputs/flutter-apk/

| APK | Bytes | SHA-256 |
|---|---:|---|
| app-arm64-v8a-release.apk | 18284026 | 4a40cb29b227683308637fc292538be7c8ea08b5dd1b4b5161ce14d2733071c1 |
| app-armeabi-v7a-release.apk | 15920450 | b4c8286e652f2921ecfb8741e34b73b97bb0bb1c0ee14283370cfb93f56142e3 |
| app-release.apk | 50403908 | e3d727bef8841318b946d5fe9cf58cc9132498bc5932e97efb6f67e6f64355e2 |
| app-x86_64-release.apk | 19536164 | e72e964e7fdf6a17de2185d5e2bf97db470581948a5695fe08e9ebd3694409d2 |

## Static audit and limitations

The release manifest includes image and selected-photo access, legacy read through API 32, write through API 28 and an internal receiver permission. No Internet permission. No analytics, cloud integration or sensitive debug logging found in the reviewed app code. Fonts and artwork are bundled. Standard, round and adaptive icons, native splash resources including API 31 variants and light/dark themes are configured.

Swipes queue intent. Review checks explicit approval before submission. Native code rechecks access and uses MediaStore IDs, batches of up to 200, platform delete/write prompts on API 30+, recoverable deletion consent on API 29 and legacy write access below. Moves require API 30+ and check collisions. Cancellation cannot reverse prior completed batches. Automated coverage includes undo, review cancellation, stale selections, retry, revoked access and local progress. SharedPreferences stores checkpoints. Reused MediaStore IDs after a database rebuild may require Start Fresh.

Three-preview session window and 60-row pages limit preview work. API 24–25 queries lack a provider limit. Album counts scan all accessible metadata. Long resumes, expanded ID sets and session history may cost time and memory.

## Public verification · 2026-12-23 IST

Published [v1.0.0](https://github.com/Anirudh-Chakraborty/Swipe-Cleaner-Flutter/releases/tag/v1.0.0) on 2026-12-23 IST (2026-12-22 19:15:08 UTC) from commit 4195cab. The owner confirmed physical phone testing and an encrypted keystore backup.

The release page and all five direct downloads returned HTTP 200 without authentication after redirects. SHA256SUMS.txt and all four APKs matched the local files byte for byte. The downloaded APKs matched the hashes and sizes above. Build Tools 36.0.0 verified the same production certificate, package, version, minimum API 24 and expected ABIs. Folder moves require API 30 or later.
