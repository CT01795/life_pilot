#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { printf '%s\n' "$*" >&2; exit 1; }

platform=${1:-}
mode=${2:-release}
device=${3:-}
case "$mode" in debug|release) ;; *) fail "Mode must be debug or release." ;; esac
case "$platform" in
  ios|android) [[ -n "$device" ]] || fail "Usage: bash tool/install_native.sh $platform $mode DEVICE_ID" ;;
  macos) ;;
  *) fail "Usage: bash tool/install_native.sh {ios|macos|android} {debug|release} [DEVICE_ID]" ;;
esac

command -v flutter >/dev/null || fail "Add the project Flutter SDK to PATH."
if [[ "$platform" == ios ]]; then
  identities=$(security find-identity -v -p codesigning)
  grep -Fq '"Apple Development:' <<< "$identities" ||
    fail "Install the Apple Development certificate and private key in Keychain for the project's development team."
elif [[ "$platform" == macos ]]; then
  identities=$(security find-identity -v -p codesigning)
  if [[ -z "${LIFE_PILOT_APPLE_IDENTITY:-}" ]]; then
    identity=$(printf '%s\n' "$identities" | awk '/"Apple Development:/ {print $2}')
    [[ "$identity" =~ ^[[:xdigit:]]{40}$ ]] ||
      fail "Install the Apple Development certificate and private key in Keychain, or set LIFE_PILOT_APPLE_IDENTITY to its hash."
  else
    identity=$LIFE_PILOT_APPLE_IDENTITY
  fi
  [[ "$identity" =~ ^[[:xdigit:]]{40}$ ]] && grep -Fq "$identity" <<< "$identities" ||
    fail "The configured Apple signing identity is unavailable in Keychain."
fi

case "$platform" in
  ios)
    # Resolve packages in Flutter's own cache ahead of its timed settings query.
    if [[ -f ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift ]]; then
      xcodebuild -resolvePackageDependencies -workspace ios/Runner.xcworkspace \
        -scheme Runner -clonedSourcePackagesDirPath "$PWD/build/ios/SourcePackages" \
        -skipPackageUpdates
    fi
    if [[ "$mode" == debug ]]; then
      exec flutter run --debug -d "$device" --verbose
    fi
    # Build for a generic device so wireless discovery does not govern compilation.
    flutter build ios --release --verbose
    app=build/ios/iphoneos/Runner.app
    codesign --verify --deep --strict "$app"
    xcrun devicectl device install app --device "$device" "$app" --timeout 90
    xcrun devicectl device process launch --device "$device" com.minavi.lifepilot --timeout 30
    ;;
  macos)
    flutter build macos "--$mode"
    configuration=Release
    entitlements=Release
    if [[ "$mode" == debug ]]; then
      configuration=Debug
      entitlements=DebugProfile
    fi
    app="build/macos/Build/Products/$configuration/life_pilot.app"
    # Sign embedded code first. Keep the app's sandbox and runtime settings.
    while IFS= read -r -d '' component; do
      codesign --force --sign "$identity" --preserve-metadata=entitlements,flags "$component"
    done < <(find "$app/Contents/Frameworks" -depth \( -type d \( -name '*.framework' -o -name '*.app' -o -name '*.xpc' \) -o -type f -name '*.dylib' \) -print0)
    codesign --force --sign "$identity" --preserve-metadata=flags \
      --entitlements "macos/Runner/$entitlements.entitlements" "$app"
    codesign --verify --deep --strict "$app"
    if [[ "$mode" == release ]]; then
      install_dir=${LIFE_PILOT_MAC_INSTALL_DIR:-/Applications}
      target="$install_dir/life_pilot.app"
      if pgrep -f "^$target/Contents/MacOS/life_pilot$" >/dev/null; then
        fail "Quit Life Pilot before replacing it. The signed build is ready at $app."
      fi
      stage=$(mktemp -d "$install_dir/.life-pilot-update.XXXXXX")
      ditto "$app" "$stage/life_pilot.app"
      codesign --verify --deep --strict "$stage/life_pilot.app"
      if [[ -d "$target" ]]; then
        mv "$target" "$stage/previous.app"
      fi
      if ! mv "$stage/life_pilot.app" "$target"; then
        if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$target"; fi
        fail "Could not install Life Pilot at $target."
      fi
      if [[ -d "$stage/previous.app" ]]; then
        printf 'Previous app saved at %s\n' "$stage/previous.app"
      else
        rmdir "$stage"
      fi
      app=$target
    fi
    open -n "$app"
    ;;
  android)
    sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}
    adb="$sdk/platform-tools/adb"
    [[ -x "$adb" ]] || fail "Android platform-tools not found under $sdk."
    "$adb" -s "$device" get-state | grep -qx device || fail "Connect the device and authorize USB debugging."
    package=com.minavi.life_pilot
    unset LIFE_PILOT_ANDROID_RECOVERY_PROBE LIFE_PILOT_ANDROID_SEPARATE_DEBUG
    if [[ "$mode" == release ]]; then
      [[ -s android/key.properties ]] || fail "Restore android/key.properties and the original release keystore before building. See android/upload-key.properties.example."
    elif [[ "${LIFE_PILOT_ANDROID_LEGACY_DEBUG:-0}" != 1 ]]; then
      export LIFE_PILOT_ANDROID_SEPARATE_DEBUG=1
      package+=.debug
    fi
    flutter build apk "--$mode"
    apk="build/app/outputs/flutter-apk/app-$mode.apk"
    packages=$("$adb" -s "$device" shell pm list packages "$package" | tr -d '\r')
    if grep -Fxq "package:$package" <<< "$packages"; then
      installed=$("$adb" -s "$device" shell pm path "$package")
      apksigner=$(find "$sdk/build-tools" -name apksigner -type f | sort | tail -1)
      [[ -x "$apksigner" ]] || fail "Install Android SDK Build Tools to check APK signing certificates."
      temp=$(mktemp -d)
      trap 'rm -rf "$temp"' EXIT
      base=$(printf '%s\n' "$installed" | tr -d '\r' | sed -n 's/^package:\(.*\/base\.apk\)$/\1/p' | head -1)
      [[ -n "$base" ]] || fail "Could not locate the installed base APK."
      "$adb" -s "$device" pull "$base" "$temp/base.apk" >/dev/null
      fingerprints() {
        "$apksigner" verify --print-certs "$1" | awk '/certificate SHA-256 digest:/ {print $NF}' | sort -u
      }
      old=$(fingerprints "$temp/base.apk")
      new=$(fingerprints "$apk")
      [[ -n "$old" && "$old" == "$new" ]] ||
        fail "Installed $package uses a different signing certificate. Restore the original keystore or install from the original distribution channel."
    fi
    "$adb" -s "$device" install --no-streaming -r "$apk"
    "$adb" -s "$device" shell am start -W -n "$package/com.minavi.life_pilot.MainActivity"
    ;;
esac
