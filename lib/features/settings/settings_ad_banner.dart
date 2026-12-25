import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:smokefree/core/config/purchases_ready_provider.dart';
import 'package:smokefree/core/l10n/generated/app_localizations.dart';
import 'package:smokefree/features/paywall/premium_status_provider.dart';
import 'package:smokefree/features/settings/admob_consent.dart';

class SettingsAdBanner extends ConsumerWidget {
  const SettingsAdBanner({super.key});

  static const bool _testEnabled =
      kDebugMode && bool.fromEnvironment('ADMOB_TEST_ADS');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) return const SizedBox.shrink();

    final unitId = _testEnabled ? _testUnitId : liveBannerUnitId;
    if (unitId == null) return const SizedBox.shrink();

    final freeUser = ref.watch(purchasesReadyProvider) &&
        ref.watch(isPremiumProvider).asData?.value == false;
    if (_testEnabled) {
      return freeUser ? _bannerFor(unitId) : const SizedBox.shrink();
    }

    final consent = ref.watch(adMobConsentProvider).asData?.value;
    if (consent == null) return const SizedBox.shrink();
    return Column(
      children: [
        if (freeUser && consent.canShowAds) _bannerFor(unitId),
        if (consent.showPrivacyOptions)
          TextButton(
            onPressed:
                ref.read(adMobConsentProvider.notifier).showPrivacyOptions,
            child: Text(L10n.of(context).settingsAdPrivacyOptions),
          ),
      ],
    );
  }

  static String? get _testUnitId => switch (defaultTargetPlatform) {
        TargetPlatform.android => 'ca-app-pub-3940256099942544/9214589741',
        TargetPlatform.iOS => 'ca-app-pub-3940256099942544/2435281174',
        _ => null,
      };

  Widget _bannerFor(String adUnitId) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.floor();
        return _Banner(
          key: ValueKey((adUnitId, width)),
          adUnitId: adUnitId,
          width: width,
        );
      },
    );
  }
}

class _Banner extends StatefulWidget {
  const _Banner({
    required super.key,
    required this.adUnitId,
    required this.width,
  });

  final String adUnitId;
  final int width;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  static Future<InitializationStatus>? _initialization;

  BannerAd? _banner;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await (_initialization ??= MobileAds.instance.initialize());
    } on Exception catch (error) {
      debugPrint('[AdMob] SDK initialization failed: ${error.runtimeType}.');
      _initialization = null;
      return;
    }
    if (!mounted) return;

    try {
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
        widget.width,
      );
      if (!mounted) return;
      if (size == null) {
        debugPrint('[AdMob] Adaptive banner size unavailable.');
        return;
      }

      final banner = BannerAd(
        adUnitId: widget.adUnitId,
        size: size,
        request: const AdRequest(nonPersonalizedAds: true),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || ad != _banner) return;
            debugPrint('[AdMob] Banner loaded.');
            setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            if (ad != _banner) return;
            debugPrint('[AdMob] Banner load failed: '
                'domain=${error.domain}, code=${error.code}.');
            _discardBanner();
          },
        ),
      );
      _banner = banner;
      debugPrint('[AdMob] Requesting banner.');
      await banner.load();
    } on Exception catch (error) {
      debugPrint('[AdMob] Banner request failed: ${error.runtimeType}.');
      _discardBanner();
    }
  }

  void _discardBanner() {
    final banner = _banner;
    _banner = null;
    if (banner != null) unawaited(banner.dispose());
  }

  @override
  void dispose() {
    _discardBanner();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _banner;
    if (!_loaded || banner == null) return const SizedBox.shrink();

    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 24),
        child: SizedBox(
          width: banner.size.width.toDouble(),
          height: banner.size.height.toDouble(),
          child: AdWidget(ad: banner),
        ),
      ),
    );
  }
}
