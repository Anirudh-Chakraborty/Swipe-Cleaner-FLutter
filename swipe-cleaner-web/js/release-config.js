// Enable only after verifying every public asset and its signing certificate.
const release = {
  verified: false,
  base: "https://github.com/Anirudh-Chakraborty/Swipe-Cleaner-FLutter/releases/download/",
  version: "v1.0.0",
  date: "", // Fill from GitHub published_at (UTC) after publication.
  android: "7.0",
  notes: "Initial release with offline photo review and organization. Folder moves require Android 11 or later.",
  files: [
    {
      "arch": "ARM64",
      "name": "app-arm64-v8a-release.apk",
      "bytes": 18284026,
      "sha256": "4a40cb29b227683308637fc292538be7c8ea08b5dd1b4b5161ce14d2733071c1"
    },
    {
      "arch": "ARMv7",
      "name": "app-armeabi-v7a-release.apk",
      "bytes": 15920450,
      "sha256": "b4c8286e652f2921ecfb8741e34b73b97bb0bb1c0ee14283370cfb93f56142e3"
    },
    {
      "arch": "Universal",
      "name": "app-release.apk",
      "bytes": 50403908,
      "sha256": "e3d727bef8841318b946d5fe9cf58cc9132498bc5932e97efb6f67e6f64355e2"
    },
    {
      "arch": "x86_64",
      "name": "app-x86_64-release.apk",
      "bytes": 19536164,
      "sha256": "e72e964e7fdf6a17de2185d5e2bf97db470581948a5695fe08e9ebd3694409d2"
    }
  ],
};
