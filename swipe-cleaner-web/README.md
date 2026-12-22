# Swipe Cleaner website

Static HTML, CSS and vanilla JS. No runtime dependencies. Only this directory belongs on Vercel.

## Preview locally

From this directory run `node build.mjs` with Node 18+ and then `python3 -m http.server 8000 --directory dist --bind 127.0.0.1`. Open http://localhost:8000. Rebuild after editing. For quick edits serve the source directory instead. The build generates the sitemap, canonical URLs, social image URL and robots sitemap entry.

## Deploy manually

Import the repository into Vercel and choose swipe-cleaner-web as Root Directory (or use the extracted site as its own project). Choose Other, skip dependency installation, use `node build.mjs` and output directory `dist` as configured in vercel.json. Set SITE_URL to your final HTTPS origin without a path for custom domains. Otherwise the build uses VERCEL_PROJECT_PRODUCTION_URL or VERCEL_URL. Keep Vercel system environment variables enabled. Preview both pages, check sitemap.xml and the social image, then promote when ready. For manual-only releases use the Vercel CLI from this directory without Git integration.

## Publish an Android release

1. Publish a stable public GitHub release. Include a signed Universal APK and optionally smaller ARM64, ARMv7 or x86_64 APKs. Use a numeric tag such as v1.0.0 and simple filenames containing letters, digits, dots, hyphens or underscores.
2. Download each asset signed out. Run `apksigner verify --verbose --print-certs file.apk` and compare the signing certificate fingerprint with the trusted production fingerprint. Confirm minimum Android version and ABIs against the artifacts. Never list debug or profile builds.
3. In js/release-config.js confirm base matches the repository’s direct download prefix. Set version to the exact tag, date to YYYY-MM-DD, android to the minimum Android version string, and notes to verified plain text. For each file enter arch, exact asset name, integer bytes from `wc -c < file.apk` and sha256 from `shasum -a 256 file.apk`. Compare with the original signed artifacts. The site joins base + version + "/" + name.
4. Set verified to true last. This is a manual attestation. The site validates metadata shape and cannot verify remote signatures or availability. Set it back to false to pause downloads.
5. Run `node build.mjs`, preview dist, and test each download signed out, including on Android. Check retry, help, checksums and installation. Publish the website only after approval.

## Assets

Quick Clean and home are actual Android emulator captures. The sample lake photo was imported for Quick Clean. The website mark is an original SVG. Inter is bundled with its OFL license. Sample photographs are from Unsplash under https://unsplash.com/license
- https://images.unsplash.com/photo-1501785888041-af3ef285b470
- https://images.unsplash.com/photo-1470770841072-f978cf4d019e
- https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05
- https://images.unsplash.com/photo-1500530855697-b586d89ba3ee
