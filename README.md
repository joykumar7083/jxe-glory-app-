# YUTA BR GLORY

Premium Flutter Android personal dashboard.

## Source
The complete Flutter source is stored in `yuta_br_glory_flutter_source.zip`. Extract it to get the Flutter project, Android manifest, and GitHub Actions workflow.

## API
Base URL: `http://165.99.219.71:25567`

This build intentionally uses HTTP as requested. Credentials and session cookies are not encrypted in transit; use only on a trusted network and do not reuse important passwords.

## Build
Extract the ZIP, open the `yuta_br_glory` folder, then run:

```bash
flutter pub get
flutter analyze
flutter build apk --release
```
