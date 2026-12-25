import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:smokefree/core/config/purchases_ready_provider.dart';
import 'package:smokefree/features/paywall/premium_status_provider.dart';

String? get liveBannerUnitId {
  if (kIsWeb || !kReleaseMode) return null;

  final enabled = defaultTargetPlatform == TargetPlatform.android
      ? const bool.fromEnvironment('ADMOB_LIVE_ADS', defaultValue: true)
      : const bool.fromEnvironment('ADMOB_LIVE_ADS');
  if (!enabled) return null;

  final unitId = switch (defaultTargetPlatform) {
    TargetPlatform.android => const String.fromEnvironment(
        'ADMOB_ANDROID_BANNER_ID',
        defaultValue: 'ca-app-pub-5084936695202470/5583782866',
      ),
    TargetPlatform.iOS => const String.fromEnvironment('ADMOB_IOS_BANNER_ID'),
    _ => '',
  };
  return unitId.isEmpty ? null : unitId;
}

bool isLiveAdMobPair(String appId, String unitId) {
  final app = RegExp(r'^(ca-app-pub-\d{16})~\d{10}$').firstMatch(appId);
  final unit = RegExp(r'^(ca-app-pub-\d{16})/\d{10}$').firstMatch(unitId);
  final publisher = app?.group(1);
  return publisher != null &&
      publisher != 'ca-app-pub-3940256099942544' &&
      publisher == unit?.group(1);
}

typedef AdMobConsentStatus = ({bool canShowAds, bool showPrivacyOptions});

const AdMobConsentStatus _unavailable = (
  canShowAds: false,
  showPrivacyOptions: false,
);

final adMobConsentProvider =
    AsyncNotifierProvider.autoDispose<AdMobConsent, AdMobConsentStatus>(
        AdMobConsent.new);

class AdMobConsent extends AsyncNotifier<AdMobConsentStatus> {
  static const _native = MethodChannel('smokefree/admob');
  final ConsentInformation _consent = ConsentInformation.instance;
  Future<bool>? _initialConsent;

  @override
  Future<AdMobConsentStatus> build() async {
    final unitId = liveBannerUnitId;
    if (unitId == null) return _unavailable;
    final purchasesReady = ref.watch(purchasesReadyProvider);
    final freeUser =
        purchasesReady && ref.watch(isPremiumProvider).asData?.value == false;

    try {
      final appId = await _native.invokeMethod<String>('getAppId');
      if (!isLiveAdMobPair(appId ?? '', unitId)) {
        debugPrint('[AdMob] Banner skipped: invalid app and ad unit IDs.');
        return _unavailable;
      }
      if (!freeUser) return await _readStatus(allowAds: false);

      final formSucceeded = await (_initialConsent ??= _requestConsent());
      if (!ref.mounted) return _unavailable;
      // UMP may still allow requests using the consent from a previous session.
      final status = await _readStatus(allowAds: true);
      if (formSucceeded && ref.mounted) ref.keepAlive();
      return status;
    } on Exception catch (error) {
      debugPrint('[AdMob] Consent check failed: ${error.runtimeType}.');
      return _unavailable;
    }
  }

  Future<bool> _requestConsent() async {
    final updated = Completer<bool>();
    _consent.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => updated.complete(true),
      (error) {
        debugPrint('[AdMob] Consent update failed: code=${error.errorCode}.');
        updated.complete(false);
      },
    );
    final succeeded = await updated.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        debugPrint('[AdMob] Consent update timed out.');
        return false;
      },
    );
    if (!succeeded || !ref.mounted) return false;

    var formSucceeded = false;
    await ConsentForm.loadAndShowConsentFormIfRequired((error) {
      formSucceeded = error == null;
      if (error != null) {
        debugPrint('[AdMob] Consent form failed: code=${error.errorCode}.');
      }
    });
    return formSucceeded;
  }

  Future<void> showPrivacyOptions() async {
    final previous = state.asData?.value;
    if (previous == null || !previous.showPrivacyOptions) return;
    state = const AsyncLoading();
    try {
      var formSucceeded = false;
      await ConsentForm.showPrivacyOptionsForm(
        (error) => formSucceeded = error == null,
      );
      if (!ref.mounted) return;

      final freeUser = ref.read(purchasesReadyProvider) &&
          ref.read(isPremiumProvider).asData?.value == false;
      final updated = await _readStatus(allowAds: freeUser && formSucceeded);
      if (ref.mounted) state = AsyncData(updated);
    } on Exception {
      if (ref.mounted) {
        state = const AsyncData((canShowAds: false, showPrivacyOptions: true));
      }
    }
  }

  Future<AdMobConsentStatus> _readStatus({required bool allowAds}) async {
    final privacyStatus = await _consent.getPrivacyOptionsRequirementStatus();
    return (
      canShowAds: allowAds && await _consent.canRequestAds(),
      showPrivacyOptions:
          privacyStatus == PrivacyOptionsRequirementStatus.required,
    );
  }
}
