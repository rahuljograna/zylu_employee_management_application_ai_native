# Zylu People — Flutter client

Flutter 3.50 client for the employee directory. See the
[root README](../README.md) for the full project and backend setup.

```bash
flutter pub get
flutter run -d chrome          # or: flutter run -d macos
```

The API defaults to `http://127.0.0.1:8000/api/v1`. Override it with:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

`10.0.2.2` is the host machine from an Android emulator; use your LAN IP for a
physical device.

```bash
flutter test      # 29 tests
flutter analyze
```

- UI spec: [`spec/03-ui-spec.md`](../spec/03-ui-spec.md)
- Architecture: [`docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md)
