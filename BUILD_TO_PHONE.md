# Building Guitar Tabs App to Your Phone

## Prerequisites

### On Your Android Phone:
1. Open **Settings** → **About Phone**
2. Tap **Build Number** 7 times to enable Developer Mode
3. Go to **Settings** → **System** → **Developer Options**
4. Enable **USB Debugging**
5. Connect your phone to your Mac via USB cable

## Build Instructions

### Option 1: Debug Build (Fastest, for testing)

1. **Connect your phone via USB**
   - When prompted on your phone, allow USB debugging from this computer

2. **Verify connection**
   ```bash
   flutter devices
   ```
   You should see your Android device listed

3. **Run the app directly on your phone**
   ```bash
   flutter run
   ```
   This will install and run the app on your phone with hot reload enabled

### Option 2: Release APK (Optimized, installable)

1. **Build the APK**
   ```bash
   flutter build apk --release
   ```
   This creates an optimized APK at: `build/app/outputs/flutter-apk/app-release.apk`

2. **Transfer the APK to your phone**
   - Use a USB cable and copy it to your phone's Downloads folder
   - Or use `adb install`:
     ```bash
     adb install build/app/outputs/flutter-apk/app-release.apk
     ```

3. **Install on your phone**
   - Open the APK file from your phone's file manager
   - Allow installation from unknown sources if prompted
   - Tap Install

### Option 3: Split APKs (Smaller file size)

Build separate APKs for different architectures:
```bash
flutter build apk --split-per-abi
```
This creates smaller APKs in `build/app/outputs/flutter-apk/`:
- `app-armeabi-v7a-release.apk` (older phones)
- `app-arm64-v8a-release.apk` (most modern phones)
- `app-x86_64-release.apk` (emulators)

Install the appropriate one for your device (arm64-v8a for most modern phones).

## Troubleshooting

### Phone not detected
```bash
# Check connected devices
adb devices

# If empty, try:
adb kill-server
adb start-server
```

### Permission denied on phone
- Check your phone for a popup asking to allow USB debugging
- Make sure to check "Always allow from this computer"

### App won't install
- Go to phone Settings → Security → Enable "Install from Unknown Sources"
- Or use Settings → Apps → Special Access → Install Unknown Apps

## For iOS (if you have a Mac and iPhone)

### Prerequisites:
1. Install Xcode from App Store
2. Run: `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`
3. Run: `sudo xcodebuild -runFirstLaunch`
4. Install CocoaPods: `sudo gem install cocoapods`

### Build for iOS:
1. Connect iPhone via USB
2. Open Xcode and sign the app with your Apple ID
3. Run: `flutter run`

## Quick Commands Reference

```bash
# See all available devices
flutter devices

# Run on specific device
flutter run -d <device-id>

# Build release APK
flutter build apk --release

# Build App Bundle (for Google Play Store)
flutter build appbundle --release

# Install directly via ADB
adb install path/to/app.apk

# Uninstall app
adb uninstall com.example.guitar_tabs_flutter
```
