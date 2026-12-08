# YUTA BR GLORY

Premium blue/white Flutter Android client for the existing AIOHTTP backend.

## Source archive

Upload the generated `source.zip` from this project to the repository root. The GitHub Actions workflow expects that exact filename and unpacks it before building the Android app.

## API

Base URL: `http://165.99.219.71:25567`

The app uses the backend's cookie-based login/register flow, dashboard statistics, guild squad launch, account actions, squad overview, history, notices, coupon redemption, and password change.

## Build

After `source.zip` is present in the repository, open **Actions → Build YUTA BR GLORY APK → Run workflow**. The release APK is uploaded as the `yuta-br-glory-release-apk` artifact.

## HTTP warning

HTTP is retained as requested. Credentials and session cookies are not encrypted in transit. Use only on a trusted network; HTTPS is recommended before public production use.
