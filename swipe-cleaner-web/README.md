# Swipe Cleaner website

Static HTML, CSS and vanilla JS. No runtime dependencies. Only this directory belongs on Vercel.

## Preview locally

From this directory run `node build.mjs` with Node 18+ and then `python3 -m http.server 8000 --directory dist --bind 127.0.0.1`. Open http://localhost:8000. Rebuild after editing. For quick edits serve the source directory instead. The build generates the sitemap, canonical URLs, social image URL and robots sitemap entry.

## Deploy manually

Import the repository into Vercel and choose swipe-cleaner-web as Root Directory (or use the extracted site as its own project). Choose Other, skip dependency installation, use `node build.mjs` and output directory `dist` as configured in vercel.json. Set SITE_URL to your final HTTPS origin without a path for custom domains. Otherwise the build uses VERCEL_PROJECT_PRODUCTION_URL or VERCEL_URL. Keep Vercel system environment variables enabled. Preview both pages, check sitemap.xml and the social image, then promote when ready. For manual-only releases use the Vercel CLI from this directory without Git integration.

## Publish an Android release

1. Publish signed APKs and notes in a stable GitHub release in Anirudh-Chakraborty/Swipe-Cleaner-FLutter. Verify compatibility against the actual release build.
2. Edit js/release-config.js. Set version to the display tag, date to YYYY-MM-DD, android to the verified compatibility text and notes to the full GitHub release tag URL.
3. Add one files entry per actual APK using the commented shape. Use ARM64 first (exact label for the recommendation), Universal and any other available ABI labels. Copy each direct GitHub browser_download_url. Use integer bytes from GitHub or `wc -c < file.apk` and the 64 hex characters from `shasum -a 256 file.apk`. Check against the published download. Never add signing credentials or APKs here.
4. Rebuild and verify links and checksums. Missing metadata leaves the release history fallback. The demo has no gallery access. Check both modes, undo, keyboard arrows, touch, narrow widths and themes before publishing.

## Assets

Quick Clean and home are actual Android emulator captures. The sample lake photo was imported for Quick Clean. The website mark is an original SVG. Inter is bundled with its OFL license. Sample photographs are from Unsplash under https://unsplash.com/license
- https://images.unsplash.com/photo-1501785888041-af3ef285b470
- https://images.unsplash.com/photo-1470770841072-f978cf4d019e
- https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05
- https://images.unsplash.com/photo-1500530855697-b586d89ba3ee
