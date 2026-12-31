# Keepr — Google Play Store Deployment Kit

Everything needed to publish **keepr** (`com.twive.keepr`, `v0.6.0+6`) to Google Play Console.

## Folder Contents

```text
playstore/
├── README.md                          # This release & upload checklist
├── store_listing.md                   # Ready-to-paste Play Store ASO copy & Data Safety answers
├── privacy_policy.md                  # 100% offline privacy policy (host on GitHub Pages / website)
├── graphics/
│   ├── app_icon_512.png               # 512 × 512 px PNG (Play Store App Icon)
│   └── feature_graphic_1024x500.png   # 1024 × 500 px PNG (Play Store Feature Graphic)
└── screenshots/
    ├── phone/                         # 1080 × 1920 px framed marketing screenshots (recommended for Play Console)
    │   ├── 01_home_keep_room.png
    │   ├── 02_spending_calendar.png
    │   ├── 03_quick_add.png
    │   ├── 04_budgets_upcoming_bills.png
    │   ├── 05_keep_jars.png
    │   ├── 06_check_a_buy.png
    │   └── 07_custom_themes_offline.png
    └── raw/                           # 1080 × 1920 px unframed full-bleed app screenshots
        └── 01..07_*.png
```

## Google Play Release Checklist

### 1. Create a Release Signing Keystore (One-Time)
Google Play requires release builds to be signed with an upload key (never the debug key):

```powershell
keytool -genkey -v -keystore android/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `android/key.properties` (keep it out of Git):

```properties
storePassword=<YOUR_STORE_PASSWORD>
keyPassword=<YOUR_KEY_PASSWORD>
keyAlias=upload
storeFile=../upload-keystore.jks
```

Wire `signingConfigs.release` in `android/app/build.gradle.kts` before generating your Play Store bundle.

### 2. Build the Signed Android App Bundle (`.aab`)
Google Play requires an `.aab` (not `.apk`) for store uploads:

```powershell
flutter build appbundle --release
```

Output path:
`build/app/outputs/bundle/release/app-release.aab`

### 3. Upload Assets in Google Play Console
1. **Main Store Listing** → paste Title, Short description, and Full description from `store_listing.md`.
2. **App Icon** → upload `graphics/app_icon_512.png` (512 × 512 px).
3. **Feature Graphic** → upload `graphics/feature_graphic_1024x500.png` (1024 × 500 px).
4. **Phone Screenshots** → upload all 7 PNGs from `screenshots/phone/` (or `screenshots/raw/` if you prefer unframed screens).
5. **Privacy Policy** → host `privacy_policy.md` (e.g. GitHub Pages or your website) and paste the URL in Play Console → **App content → Privacy policy**.
6. **Data Safety** → copy the exact **No data collected / No data shared** answers from `store_listing.md`.
7. **Release Notes** → paste the `v0.6.0` release notes from `store_listing.md` when uploading `app-release.aab`.

## Regenerating Screenshots After UI Updates

All screenshots and store graphics are generated directly from the live `keepr` Flutter widgets:

```powershell
flutter test tool/generate_playstore_assets.dart
```
