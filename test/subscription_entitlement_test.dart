import 'package:blood_synergy_app/subscription/subscription_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);

  test('only a store-verified, unexpired entitlement grants access', () {
    expect(
        hasActiveEntitlement({
          'active': true,
          'expires_at': '2026-12-17T12:00:00Z',
        }, now),
        isTrue);
    expect(
        hasActiveEntitlement({
          'active': true,
          'expires_at': '2026-12-10T12:00:00Z',
        }, now),
        isFalse);
    expect(
        hasActiveEntitlement({
          'active': false,
          'expires_at': '2026-12-17T12:00:00Z',
        }, now),
        isFalse);
    expect(hasActiveEntitlement({'active': true}, now), isFalse);
  });
}
