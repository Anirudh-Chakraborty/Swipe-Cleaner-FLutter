# Swipe Cleaner 1.0.0+1 release candidate

Unpublished. See [the test report](TEST_REPORT.md) for exact artifact measurements and remaining gates. Android treats com.anirudh.swipecleaner as a separate app from the development installation. Settings and review history do not migrate automatically. Leave the earlier installation intact.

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

## Publication gates

After tests and explicit approval, commit reviewed source and documentation only, push the approved revision and tag it v1.0.0. Draft a GitHub Release with the four verified APKs, checksum list, compatibility, installation notes and known limitations. Confirm filenames and signing evidence before authorized publication. Re-download each published asset and compare hashes. Only then complete the prepared website date per its README, mark it verified, build and test all download links. Obtain deployment approval before Vercel deployment. Keep downloads unavailable until then.

## Approved publication only

Check Vercel automatic deployments are paused before pushing. Review the staged diff, including signing exclusions and the Java moves. Stop if a tag already exists or the remote differs.

```bash
set -e
repo=Anirudh-Chakraborty/Swipe-Cleaner-FLutter
out=build/app/outputs/flutter-apk
(cd "$out" && shasum -a 256 -c SHA256SUMS.txt)
git add .gitignore README.md CHANGELOG.md android/app/build.gradle.kts android/app/src/main/java/com docs/{RELEASE,RELEASE_NOTES,TEST_REPORT,ROADMAP}.md swipe-cleaner-web/{README.md,js/main.js,js/release-config.js}
git diff --cached --check
git diff --cached --stat
git commit -m "Prepare Swipe Cleaner 1.0.0"
git tag -a v1.0.0 -m "Swipe Cleaner 1.0.0"
git push --atomic origin main v1.0.0
gh release create v1.0.0 -R "$repo" --verify-tag --draft --title "Swipe Cleaner v1.0.0 — Initial Release" --notes-file docs/RELEASE_NOTES.md "$out"/app{,-arm64-v8a,-armeabi-v7a,-x86_64}-release.apk "$out/SHA256SUMS.txt"
```

Review draft and five assets. With publication approval run the following in the same Bash session.

```bash
gh release edit v1.0.0 -R "$repo" --draft=false
check=$(mktemp -d)
for file in app{,-arm64-v8a,-armeabi-v7a,-x86_64}-release.apk SHA256SUMS.txt; do
  curl -fLsS "https://github.com/$repo/releases/download/v1.0.0/$file" -o "$check/$file"
  cmp "$out/$file" "$check/$file"
done
(cd "$check" && shasum -a 256 -c SHA256SUMS.txt)
gh release view v1.0.0 -R "$repo" --json publishedAt --jq '.publishedAt[:10]'
```

Only after all comparisons pass, copy the returned UTC date into swipe-cleaner-web/js/release-config.js and set verified to true. Run `cd swipe-cleaner-web && node build.mjs && python3 -m http.server 8000 --directory dist --bind 127.0.0.1`. Test all four downloads on mobile and desktop, including checksums. After separate approval run `vercel --prod` from the linked website directory. Keep the same ID and certificate for every update and repeat these checks with new metadata.
