import 'package:flutter_test/flutter_test.dart';

import 'package:smokefree/features/settings/admob_consent.dart';

void main() {
  test('allows well-formed production IDs from the same publisher', () {
    expect(
      isLiveAdMobPair(
        'ca-app-pub-1111222233334444~0123456789',
        'ca-app-pub-1111222233334444/9876543210',
      ),
      isTrue,
    );
  });

  test('rejects demo IDs, missing app IDs, and mismatched publishers', () {
    const unit = 'ca-app-pub-1111222233334444/9876543210';
    expect(isLiveAdMobPair('', unit), isFalse);
    expect(
      isLiveAdMobPair('ca-app-pub-5555666677778888~0123456789', unit),
      isFalse,
    );
    expect(
      isLiveAdMobPair(
        'ca-app-pub-3940256099942544~3347511713',
        'ca-app-pub-3940256099942544/9214589741',
      ),
      isFalse,
    );
  });
}
