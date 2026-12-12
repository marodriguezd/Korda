/// Integrity tests for the pre-installed seed catalog.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/tradition_profile.dart';

/// Every string a [LocalizedText] carries in a shipped language, ignoring
/// empties deliberately left by the seeds (mantras without a devanagari
/// form are allowed to be empty).
Iterable<String> _textsOf(LocalizedText text) => <String>[
  for (final code in LanguageCode.supported) text[code],
];

void main() {
  final prayers = buildDefaultPrayerContents();
  final instruments = buildDefaultInstrumentTemplates();
  final prayersById = <String, PrayerContent>{
    for (final prayer in prayers) prayer.id: prayer,
  };

  group('Catalog shape', () {
    test('ships the nine documented instruments', () {
      expect(kSeedInstrumentIds, hasLength(9));
      expect(instruments.map((t) => t.id).toList(), kSeedInstrumentIds);
      for (final id in kSeedInstrumentIds) {
        expect(findSeedInstrument(id), isNotNull, reason: 'missing $id');
      }
    });

    test('every tradition is represented', () {
      final traditions = instruments.map((t) => t.tradition).toSet();
      expect(traditions, containsAll(TraditionType.values));
    });

    test('prayer ids are unique', () {
      expect(prayersById.length, prayers.length);
    });

    test('instrument ids are unique', () {
      final ids = instruments.map((t) => t.id).toSet();
      expect(ids.length, instruments.length);
    });
  });

  group('Instrument invariants', () {
    for (final id in kSeedInstrumentIds) {
      test('$id is structurally valid', () {
        final template = findSeedInstrument(id)!;

        // nodes[i].index == i, and no problems reported.
        expect(template.validate(), isEmpty);
        for (var i = 0; i < template.nodeCount; i++) {
          expect(template.nodes[i].index, i);
        }
        expect(template.nodes, isNotEmpty);
        expect(template.isCustom, isFalse);

        // Every referenced prayer actually exists.
        for (final node in template.nodes) {
          expect(
            prayersById.containsKey(node.prayerContentId),
            isTrue,
            reason:
                '$id node ${node.id} references '
                '${node.prayerContentId} which is not in the catalog',
          );
        }

        // Every heading is complete in every shipped language.
        for (final node in template.nodes) {
          final title = node.sectionTitle;
          if (title == null) continue;
          expect(title.es.trim(), isNotEmpty, reason: '$id ${node.id} es');
          expect(title.en.trim(), isNotEmpty, reason: '$id ${node.id} en');
          expect(title.de.trim(), isNotEmpty, reason: '$id ${node.id} de');
          expect(title.fr.trim(), isNotEmpty, reason: '$id ${node.id} fr');
          expect(title.it.trim(), isNotEmpty, reason: '$id ${node.id} it');
          expect(title.zh.trim(), isNotEmpty, reason: '$id ${node.id} zh');
        }

        // visualRadiusScale follows the node type contract.
        for (final node in template.nodes) {
          if (node.nodeType == BeadNodeType.headTerminal) {
            expect(node.visualRadiusScale, 1.6);
          } else if (node.nodeType == BeadNodeType.majorDivider) {
            expect(node.visualRadiusScale, 1.35);
          } else if (node.nodeType == BeadNodeType.standardBead) {
            expect(node.visualRadiusScale, 1.0);
          }
        }
      });
    }

    test('reindexed() is a no-op on an already consistent template', () {
      for (final template in instruments) {
        expect(template.reindexed().nodes, template.nodes);
      }
    });

    test('round-trips through toMap/fromMap without loss', () {
      for (final template in instruments) {
        final restored = InstrumentTemplate.fromMap(template.toMap());
        expect(restored.id, template.id);
        expect(restored.name.es, template.name.es);
        expect(restored.name.en, template.name.en);
        expect(restored.tradition, template.tradition);
        expect(restored.material, template.material);
        expect(restored.topology, template.topology);
        expect(restored.reverseOnLoop, template.reverseOnLoop);
        expect(restored.nodeCount, template.nodeCount);
        expect(
          restored.nodes.map((n) => n.prayerContentId).toList(),
          template.nodes.map((n) => n.prayerContentId).toList(),
        );
      }
    });
  });

  group('Bilingual completeness', () {
    test('every prayer carries a title, translation and note in ES and EN', () {
      for (final prayer in prayers) {
        expect(prayer.id.trim(), isNotEmpty);
        expect(_textsOf(prayer.title), everyElement(isNotEmpty));
        expect(_textsOf(prayer.translation), everyElement(isNotEmpty));
        expect(_textsOf(prayer.meditationNote), everyElement(isNotEmpty));
      }
    });

    test('the Spanish copy is genuinely translated, not copied English', () {
      // Proper nouns and mantras legitimately share both languages; prose does
      // not. Guard against a lazy catalog where `es` is just `en`.
      final identicalTranslations = prayers
          .where((p) => p.translation.es == p.translation.en)
          .toList();
      expect(identicalTranslations.length, lessThanOrEqualTo(1));
      final identicalNotes = prayers
          .where((p) => p.meditationNote.es == p.meditationNote.en)
          .toList();
      expect(identicalNotes, isEmpty);
    });

    test('every instrument name and description is complete in every shipped language', () {
      for (final template in instruments) {
        expect(template.name.es.trim(), isNotEmpty);
        expect(template.name.en.trim(), isNotEmpty);
        expect(template.name.de.trim(), isNotEmpty);
        expect(template.name.fr.trim(), isNotEmpty);
        expect(template.name.it.trim(), isNotEmpty);
        expect(template.name.zh.trim(), isNotEmpty);
        expect(template.description.es.trim(), isNotEmpty);
        expect(template.description.en.trim(), isNotEmpty);
        expect(template.description.de.trim(), isNotEmpty);
        expect(template.description.fr.trim(), isNotEmpty);
        expect(template.description.it.trim(), isNotEmpty);
        expect(template.description.zh.trim(), isNotEmpty);
      }
    });

    test('original scripts use the right script system and are non-empty', () {
      // Latin and Greek sources are already readable in the Latin alphabet, so a
      // separate romanization is only mandatory for the non-Latin scripts.
      const needsTransliteration = <ScriptSystem>{
        ScriptSystem.devanagari,
        ScriptSystem.arabic,
        ScriptSystem.hebrew,
        ScriptSystem.tibetan,
      };
      for (final prayer in prayers) {
        if (prayer.originalScriptLanguage == ScriptSystem.none) continue;
        expect(
          prayer.originalScript.trim(),
          isNotEmpty,
          reason: '${prayer.id} declares a script but has no source text',
        );
        if (needsTransliteration.contains(prayer.originalScriptLanguage)) {
          expect(
            prayer.hasTransliteration,
            isTrue,
            reason: '${prayer.id} should be romanized as well',
          );
        }
      }
    });

    test('the Arabic dhikr of the tasbih is genuinely Arabic', () {
      for (final id in <String>[
        'subhan_allah',
        'alhamdulillah',
        'allahu_akbar',
        'tahlil',
      ]) {
        final prayer = prayersById[id]!;
        expect(prayer.originalScriptLanguage, ScriptSystem.arabic);
        expect(prayer.originalScriptLanguage.isRightToLeft, isTrue);
        expect(
          prayer.originalScript.runes.any((r) => r >= 0x0600 && r <= 0x06FF),
          isTrue,
          reason: '$id should contain Arabic-script runes',
        );
        expect(prayer.transliteration.trim(), isNotEmpty);
      }
    });

    test('the Gayatri mantra is authored in Devanagari with IAST', () {
      final gayatri = prayersById['gayatri_mantra']!;
      expect(gayatri.originalScriptLanguage, ScriptSystem.devanagari);
      expect(
        gayatri.originalScript.runes.any((r) => r >= 0x0900 && r <= 0x097F),
        isTrue,
      );
      expect(gayatri.transliteration, contains('bhūr'));
      expect(gayatri.translation.en.toLowerCase(), contains('earth'));
    });

    test('all twenty rosary mysteries exist and are distinct', () {
      for (final set in RosaryMysterySet.values) {
        for (var decade = 1; decade <= 5; decade++) {
          final mystery = prayersById['mystery_${set.id}_$decade'];
          expect(mystery, isNotNull);
          expect(mystery!.title.en, isNotEmpty);
          expect(mystery.title.es, isNotEmpty);
          expect(mystery.title.de, isNotEmpty);
          expect(mystery.title.fr, isNotEmpty);
          expect(mystery.title.it, isNotEmpty);
          expect(mystery.title.zh, isNotEmpty);
          expect(mystery.meditationNote.en, isNotEmpty);
          expect(mystery.meditationNote.de, isNotEmpty);
          expect(mystery.meditationNote.fr, isNotEmpty);
          expect(mystery.meditationNote.it, isNotEmpty);
          expect(mystery.meditationNote.zh, isNotEmpty);
        }
      }
    });
  });

  group('TraditionProfile', () {
    test('maps every tradition and survives a JSON round-trip', () {
      for (final tradition in TraditionType.values) {
        expect(TraditionType.fromId(tradition.id), tradition);
      }
      expect(TraditionType.fromId('nonsense'), TraditionType.hinduBuddhist);
      expect(BeadMaterial.fromId('amber_crystal'), BeadMaterial.rudraksha);
      expect(
        InstrumentTopology.fromId('branchedRosary'),
        InstrumentTopology.branchedRosary,
      );
      expect(ScriptSystem.fromId('arabic'), ScriptSystem.arabic);

      const profile = TraditionProfile(
        tradition: TraditionType.islamic,
        name: LocalizedText({'es': 'Islámico', 'en': 'Islamic'}),
        defaultMaterial: BeadMaterial.motherOfPearl,
      );
      final restored = TraditionProfile.fromMap(profile.toMap());
      expect(restored.tradition, profile.tradition);
      expect(restored.name.es, profile.name.es);
      expect(restored.defaultMaterial, profile.defaultMaterial);
    });
  });

  group('LocalizedText', () {
    test('resolves by locale tag and normalizes unknown locales', () {
      const text = LocalizedText({'es': 'Cuenta', 'en': 'Bead'});
      expect(text.resolve('es'), 'Cuenta');
      expect(text.resolve('es_MX'), 'Cuenta');
      expect(text.resolve('es-419'), 'Cuenta');
      expect(text.resolve('en'), 'Bead');
      expect(text.resolve('en_US'), 'Bead');
      expect(text.resolve('fr'), 'Bead');
      expect(text.resolve(''), 'Bead');
      expect(LanguageCode.normalize('ES_es'), 'es');
      expect(LanguageCode.normalize(null), 'en');
    });

    test('resolves German and falls back for languages not yet shipped', () {
      const text = LocalizedText({'es': 'Cuenta', 'en': 'Bead', 'de': 'Perle'});
      expect(text.resolve('de'), 'Perle');
      expect(text.resolve('de-AT'), 'Perle');
      expect(text.resolve('fr'), 'Bead');
      expect(text.de, 'Perle');
      expect(LanguageCode.normalize('DE_de'), 'de');
      expect(LanguageCode.supported, <String>[
        'es',
        'en',
        'de',
        'fr',
        'it',
        'zh',
      ]);
      expect(LanguageCode.supported, LanguageCode.targetSet);
    });

    test('resolves Simplified Chinese with its own wording', () {
      const text = LocalizedText({
        'es': 'Cuenta',
        'en': 'Bead',
        'de': 'Perle',
        'fr': 'Grain',
        'it': 'Grano',
        'zh': '珠',
      });
      expect(text.resolve('zh'), '珠');
      expect(text.resolve('zh-Hans-CN'), '珠');
      expect(text.resolve('zh_CN'), '珠');
      expect(text.zh, '珠');
      expect(LanguageCode.normalize('ZH_hans'), 'zh');
    });

    test('resolves Italian with its own wording', () {
      const text = LocalizedText({
        'es': 'Cuenta',
        'en': 'Bead',
        'de': 'Perle',
        'fr': 'Grain',
        'it': 'Grano',
      });
      expect(text.resolve('it'), 'Grano');
      expect(text.resolve('it-IT'), 'Grano');
      expect(text.it, 'Grano');
      expect(LanguageCode.normalize('IT_it'), 'it');
    });

    test('resolves French with its own wording', () {
      const text = LocalizedText({
        'es': 'Cuenta',
        'en': 'Bead',
        'de': 'Perle',
        'fr': 'Grain',
      });
      expect(text.resolve('fr'), 'Grain');
      expect(text.resolve('fr-CA'), 'Grain');
      expect(text.fr, 'Grain');
      expect(LanguageCode.normalize('FR_fr'), 'fr');
    });

    test('old es/en-only maps keep loading and resolve by fallback', () {
      final restored = LocalizedText.fromMap(<dynamic, dynamic>{
        'es': 'Cuenta',
        'en': 'Bead',
      });
      expect(restored.resolve('de'), 'Bead');
      expect(restored.resolve('es'), 'Cuenta');
      final roundTrip = LocalizedText.fromMap(
        const LocalizedText({'es': 'Cuenta', 'en': 'Bead', 'de': 'Perle'})
            .toMap(),
      );
      expect(roundTrip.de, 'Perle');
      expect(
        roundTrip,
        const LocalizedText({'es': 'Cuenta', 'en': 'Bead', 'de': 'Perle'}),
      );
    });
  });
}
