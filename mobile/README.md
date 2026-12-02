# Qari Mobile (Android & iOS)

Flutter mobile port of `qari` with background playback, offline downloads, live Quran radio, random recipes, Hifz ayah repeat (with A–B markers & silence gap), listening history, and all 5 themes (`Mihrab`, `Al-Andalus`, `Samarkand Lapis`, `Madinah`, `High Contrast`).

## Install

Download the latest build from GitHub Actions artifacts (or GitHub Releases on tagged versions):

- **Android:** Install `qari-android.apk` directly.
- **iOS (Sideloading / EU):** Download the unsigned `qari-ios.ipa` and install via SideStore, AltStore, LiveContainer, or Sideloadly.

## Local Development

```bash
cd mobile
flutter pub get
flutter test
flutter run
```
