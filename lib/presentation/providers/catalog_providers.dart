// Catalog providers of the Korda Riverpod graph, plus the UI clock
// the catalog screen reads.
//
// Re-exported by `app_providers.dart`.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/presentation/providers/service_providers.dart';

/// "Today" as the UI sees it. A provider, not a direct `DateTime.now()`
/// call, so previews and golden tests can pin the date (see
/// `previewSeedDate`): the catalog's Rosary selector defaults to today's
/// mystery set, and an unpinned clock makes that render depend on the
/// weekday it happens to run.
final currentDateProvider = Provider<DateTime>((ref) => DateTime.now());

// -----------------------------------------------------------------------------
// Catalog
// -----------------------------------------------------------------------------

/// Every instrument (seeded + custom) currently persisted.
class CatalogNotifier extends AsyncNotifier<List<InstrumentTemplate>> {
  @override
  Future<List<InstrumentTemplate>> build() =>
      ref.watch(storageRepositoryProvider).loadInstruments();

  Future<void> save(InstrumentTemplate template) async {
    await ref.read(storageRepositoryProvider).saveInstrument(template);
    ref.invalidateSelf();
    await future;
  }

  Future<void> delete(String id) async {
    await ref.read(storageRepositoryProvider).deleteInstrument(id);
    ref.invalidateSelf();
    await future;
  }
}

final catalogProvider =
    AsyncNotifierProvider<CatalogNotifier, List<InstrumentTemplate>>(
      CatalogNotifier.new,
    );

/// The prayer / mantra / reflection catalog used by the reader.
final prayerCatalogProvider = FutureProvider<Map<String, PrayerContent>>(
  (ref) => ref.watch(storageRepositoryProvider).loadPrayerCatalog(),
);
