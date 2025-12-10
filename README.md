# Tabidoo

A modern Flutter application for browsing, searching, and managing guitar tabs with offline support.

## Features

- 🎸 Search guitar tabs from Ultimate Guitar and Supermusic.cz
- 📱 Offline support - save tabs to your device
- 📚 Create and manage custom playlists
- ⭐ Favorite songs for quick access
- 🔍 Advanced search with filters and sorting
- 🎨 Modern, beautiful UI with dark mode
- 📊 Track your most played songs

## Prerequisites

Before running this project, make sure you have:

- **Flutter SDK** (3.0 or higher): [Installation Guide](https://docs.flutter.dev/get-started/install)
- **Git**: [Download Git](https://git-scm.com/downloads)
- **Platform-specific requirements**:
  - **Android**: Android Studio with SDK tools
  - **iOS**: Xcode (macOS only)
  - **Desktop**: Platform-specific development tools

## Getting Started

### 1. Clone the Repository

```bash
git clone https://github.com/matusravas/tabidoo.git
cd tabidoo
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Verify Flutter Installation

```bash
flutter doctor
```

Fix any issues reported by the doctor command before proceeding.

## Running the App

### Development Mode

#### Android

1. Connect your Android device or start an emulator
2. Enable USB debugging on your device
3. Run:

```bash
flutter run
```

#### iOS (macOS only)

1. Open the iOS Simulator or connect an iOS device
2. Run:

```bash
flutter run
```

#### Desktop (Windows/macOS/Linux)

```bash
# Windows
flutter run -d windows

# macOS
flutter run -d macos

# Linux
flutter run -d linux
```

## Building Release Apps

### Android APK

Build a release APK:

```bash
flutter build apk --release
```

The APK will be located at: `build/app/outputs/flutter-apk/app-release.apk`

#### Install APK to Device

```bash
# First, find your device ID
flutter devices

# Then install
flutter install -d <DEVICE_ID>
```

Or manually install:

```bash
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Android App Bundle (for Google Play)

```bash
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### iOS App (macOS only)

1. Open Xcode:

```bash
open ios/Runner.xcworkspace
```

2. Configure signing in Xcode (select your development team)

3. Build the app:

```bash
flutter build ios --release
```

4. Archive and distribute through Xcode (Product → Archive)

### Desktop Apps

#### Windows

```bash
flutter build windows --release
```

Output: `build\windows\x64\runner\Release\`

#### macOS

```bash
flutter build macos --release
```

Output: `build/macos/Build/Products/Release/`

#### Linux

```bash
flutter build linux --release
```

Output: `build/linux/x64/release/bundle/`

## Project Structure

```
lib/
├── constants/        # App colors, strings, configurations
├── models/          # Data models (TabModel, PlaylistModel)
├── screens/         # UI screens
├── services/        # Business logic (scraping, database)
└── widgets/         # Reusable UI components
```

## Key Dependencies

- `sqflite`: Local database for offline storage
- `http`: HTTP requests for fetching tabs
- `html`: HTML parsing for web scraping
- `google_fonts`: Beautiful typography
- `flutter_launcher_icons`: Custom app icons

## Database

The app uses SQLite for local storage with the following main tables:
- `tabs`: Stored guitar tabs
- `playlists`: User-created playlists
- `playlist_songs`: Many-to-many relationship
- `tab_plays`: Play tracking for statistics

## Troubleshooting

### Common Issues

**"No devices found"**
- Ensure USB debugging is enabled (Android)
- Restart adb: `adb kill-server && adb start-server`
- For iOS, trust the developer certificate on your device

**Build errors**
- Clean build: `flutter clean && flutter pub get`
- Update Flutter: `flutter upgrade`

**Android build fails**
- Check Java version (should be Java 17)
- Update Android SDK tools in Android Studio

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is for educational purposes. Please respect the terms of service of the scraped websites.

## Acknowledgments

- Guitar tabs from [Ultimate Guitar](https://www.ultimate-guitar.com)
- Guitar tabs from [Supermusic.cz](https://supermusic.cz)
