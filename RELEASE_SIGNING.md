# Life Pilot release signing

The release application ID is `com.minavi.life_pilot` on Android. The iOS bundle ID is `com.minavi.lifepilot`.

## Android / Google Play

1. Create the upload key once and keep both the keystore and passwords in a password manager and an offline backup:
   `keytool -genkeypair -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Move the keystore to `android/upload-keystore.jks`.
3. Copy `android/upload-key.properties.example` to `android/key.properties` and replace every placeholder.
4. Run `flutter build appbundle --release` to produce the store bundle. Allow Flutter to regenerate the Release plugin registrant. On Flutter 3.47.4, `--no-pub` immediately after `flutter pub get` can retain the debug-only integration test plugin in the generated Android registrant.

For a local APK, run `flutter build apk --release`. Back up the keystore and its password separately. A newly created local key cannot update an APK signed with a different key. An Android device enrolled in Google Play App Signing receives the Play-signed build through Google Play.

The real properties and keystore files are ignored by Git. A release build now fails with a clear message when signing is missing instead of silently using the debug key. Enable Play App Signing when creating the Google Play app and retain the upload key for future versions.

## iOS / App Store

iOS uses automatic signing. On the Mac, open `ios/Runner.xcworkspace` in Xcode, select Runner → Signing & Capabilities, and verify the Apple Developer team and the bundle ID `com.minavi.lifepilot`. Create the App Store archive with Product → Archive.

Certificates, provisioning profiles, `.p8` keys, and passwords must never be committed.

## macOS / App Store

The macOS bundle ID is `com.minavi.lifepilot`. Local Release uses the team's Apple Development identity. For App Store distribution, archive in Xcode and use Organizer to validate and export with distribution signing. If testing a distribution identity through the CLI, pass `LIFE_PILOT_MAC_SIGN_IDENTITY='Apple Distribution'` to Xcode. Verify the Runner and embedded frameworks use the same team.

## Internal stock administration

An internal build can use `--dart-define=STOCK_ADMIN_API_BASE_URL=https://your-stock-admin-host`. Keep this define out of store builds. Administrator Supabase reads and stock management requests have separate transports.

## Subscription prerequisites

Before enabling the purchase button, create the monthly Plus subscription in Google Play Console and App Store Connect, then connect purchase and restore handling plus server-side receipt verification to the existing subscription tables. Never grant Plus based only on a client callback.
