# Swipe Cleaner 1.0.0+1 release

Published [v1.0.0](https://github.com/Anirudh-Chakraborty/Swipe-Cleaner-Flutter/releases/tag/v1.0.0) on 2026-12-23 IST (2026-12-22 19:15:08 UTC) from commit 4195cab. See [the test report](TEST_REPORT.md) for verification results. Android treats com.anirudh.swipecleaner as a separate app from the development installation. Settings and review history do not migrate automatically. Leave the earlier installation intact.

## Signing and build

Use the existing permanent private keystore outside the checkout. Keep it securely backed up offline with separately protected recovery information. Restrict the store and android/key.properties to the owner (0600). The local Java properties file needs storeFile (absolute path), storePassword, keyAlias and keyPassword. Never put values into source control, shell arguments, logs or release notes. Avoid verbose build logs. Debug uses the usual development signer. Missing configuration blocks release and invalid keys must fail signing.

Run from the project root with the configured Flutter SDK and Android SDK.

```bash
set -e
flutter analyze
flutter test
git diff --check
flutter build apk --release
out=build/app/outputs/flutter-apk
cp "$out/app-release.apk" build/universal-verified-input.apk
env 'ORG_GRADLE_PROJECT_force-version-code-ignoring-abi=true' flutter build apk --release --split-per-abi
cp build/universal-verified-input.apk "$out/app-release.apk"
for apk in "$out"/*-release.apk; do
  apksigner verify --verbose --print-certs "$apk"
  aapt dump badging "$apk"
  shasum -a 256 "$apk"
done
(cd "$out" && shasum -a 256 *-release.apk > SHA256SUMS.txt)
```

Put the installed SDK build-tools directory on PATH. The split command suppresses Flutter's ABI version offsets for direct downloads. Check for stale outputs. Verify each sole signer against the permanent alias's public SHA-256 certificate fingerprint using keytool -list -v with interactive password entry. Compare package, SDKs, version and native-code entries to the report. Regenerate evidence after any rebuild.

## Physical phone checklist

- [ ] Use a spare phone or clean test device with only disposable images. Check for an existing app first. If the same package has a different signer, stop. Android rejects the update. Uninstalling loses local checkpoints and settings. Do not uninstall or clear storage.
- [ ] Choose universal when unsure, otherwise match the device ABI. Verify the file checksum before and after USB transfer. Open the APK from Downloads and follow Android's normal prompts only on an authorized device. Respect security warnings and managed-device restrictions.
- [ ] Start in airplane mode before first launch. Check launcher, round/adaptive icons, splash, onboarding, light and dark modes. Test denied, limited where available, full and revoked access.
- [ ] Test both gesture modes, buttons, ambiguous drags, final-card undo, removal from review and empty review. Cancel app confirmation and Android consent independently. Verify originals and checkpoint counts after each.
- [ ] With disposable fixtures only, approve the exact reviewed batch. Verify moves on API 30+, collisions, mixed outcomes, partial cancellation and retry. Confirm actual media and summary agree. Test legacy deletion on API 24–29 separately. System prompts vary by API and ownership.
- [ ] Test save/exit, restart, discard, Start Fresh, newly added images, interrupted consent and large albums. Measure memory and responsiveness during long resumes.
- [ ] Test a higher-code same-signer update over a previous production build when available. Confirm settings and progress survive. Increment the pubspec build number above every distributed code for each update and advance the version name. Retain this signing identity.

## Website activation

The owner completed phone testing and an encrypted keystore backup. The five public files passed verification. The local website enables direct ARM64 downloads and offers Universal, ARMv7 and x86_64 alternatives. The configuration uses the UTC publication date. Deployment requires separate owner approval.

For future releases, follow the [website checklist](../swipe-cleaner-web/README.md#publish-an-android-release). Verify the public checksum file against the local original and confirm every downloaded APK matches its listed digest and production signer before activation.
