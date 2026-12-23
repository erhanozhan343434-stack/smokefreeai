# smokefree

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## AdMob test banner

Run the app on an Android or iOS device with
`flutter run --dart-define=ADMOB_TEST_ADS=true`. In debug builds, open Settings
and scroll to the bottom with a free account to see Google's sample banner.
The banner stays hidden when the subscription status is unavailable.

## Live AdMob configuration

Register the Android and iOS apps separately. Both use
`com.smokefreeai.mobile` as their package or bundle identifier.

- Android release builds use the production app and banner IDs by default.
  Override them with the `ADMOB_ANDROID_APP_ID` environment variable and
  `--dart-define=ADMOB_ANDROID_BANNER_ID=...`, or disable live ads with
  `--dart-define=ADMOB_LIVE_ADS=false`.
- For iOS, set `ADMOB_IOS_APP_ID` in `ios/Flutter/AdMob.xcconfig` or override
  it as an Xcode build setting. Pass `--dart-define=ADMOB_LIVE_ADS=true` and
  `--dart-define=ADMOB_IOS_BANNER_ID=...` to the release build.
- Configure the applicable messages in AdMob Privacy & messaging before
  enabling live ads. The Settings banner requires Google UMP's permission to
  request ads and allows users to reopen privacy options when required.

Live requests use non-personalized banners without quit-profile or health
data. Sample IDs, invalid IDs, and app IDs and ad units from different
publishers cannot enable live requests.
