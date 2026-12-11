# SmartExpense mobile client

The Flutter app targets Android and iOS. The repository-level [README](../README.md) covers the full stack, environment variables, security notes, and backend setup.

## Run

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Use `http://127.0.0.1:8000/api/v1` for the iOS simulator or the development machine's LAN address for a physical device. The sign-in screen includes an offline synthetic demo that does not need the API.

## Check

```bash
dart format lib test integration_test
flutter analyze
flutter test
flutter test integration_test/app_flow_test.dart -d emulator-5554
```

Receipt scanning uses the device camera or photo library. The native projects include development descriptions and local-network settings; set the API base URL with `--dart-define` when it differs from the Android emulator default.
