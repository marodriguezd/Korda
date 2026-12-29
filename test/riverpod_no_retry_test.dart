/// Riverpod 3 retries failed providers by default; Korda disables that
/// (see [kordaNoRetry]), so a deterministic local failure must surface as
/// an `AsyncError` at once, not after a backoff of retries.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:korda/presentation/providers/app_providers.dart';

void main() {
  test('a failing FutureProvider reaches AsyncError immediately', () async {
    var attempts = 0;
    final failing = FutureProvider<int>((ref) async {
      attempts++;
      throw Exception('boom');
    });
    final container = ProviderContainer(retry: kordaNoRetry);
    addTearDown(container.dispose);

    await expectLater(
      container.read(failing.future),
      throwsA(isA<Exception>()),
    );

    expect(container.read(failing), isA<AsyncError<int>>());
    expect(attempts, 1);
  });
}
