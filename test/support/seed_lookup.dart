/// Test-side lookups over the shipped seed catalog.
///
/// Production code loads seeds through the storage layer, so the by-id
/// lookups live here, on the test side, instead of in the public API of
/// `lib/data/seeds/`.
library;

import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';

final Map<String, InstrumentTemplate> _instrumentsById =
    <String, InstrumentTemplate>{
      for (final t in buildDefaultInstrumentTemplates()) t.id: t,
    };

final Map<String, PrayerContent> _prayersById = <String, PrayerContent>{
  for (final p in buildDefaultPrayerContents()) p.id: p,
};

/// The seeded instrument with [id], or `null` when unknown.
InstrumentTemplate? seedInstrumentById(String id) => _instrumentsById[id];

/// The seeded prayer content with [id], or `null` when unknown.
PrayerContent? seedPrayerById(String id) => _prayersById[id];
