import 'package:flutter_test/flutter_test.dart';

import '../misc/iast_to_plain_english.dart';

void main() {
  group('IastToPlainEnglish smart final-a policy', () {
    test('keeps final a when dropping it leaves an awkward cluster', () {
      const cases = <String, String>{
        'Kṛṣṇa': 'Krishna',
        'Sūrya': 'Surya',
        'yajña': 'yagya',
        'mantra': 'mantra',
        'mitra': 'mitra',
        'putra': 'putra',
        'citra': 'chitra',
        'sūkṣma': 'sukshma',
        'svapna': 'svapna',
        'duḥkha': 'duhkha',
        'vṛddha': 'vriddha',
        'kṛtsna': 'kritsna',
        'sva': 'sva',
        'Dharma': 'Dharma',
        'brahma': 'brahma',
        'Aśvattha': 'Ashvattha',
        'ŚivaLiṅga': 'ShivaLinga',
        'cakra': 'chakra',
        'vajra': 'vajra',
        'agra': 'agra',
        'nigraha': 'nigraha',
        'kārtikeya': 'kartikeya',
        'nārāyaṇīya': 'narayaniya',
        'putrāya': 'putraya',
        'putrasya': 'putrasya',
        'vākya': 'vakya',
        'satya': 'satya',
        'nitya': 'nitya',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('still drops final a for words with acceptable endings', () {
      const cases = <String, String>{
        'Rāma': 'Ram',
        'vrata': 'vrat',
        'svara': 'svar',
        'govinda': 'govind',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });
  });

  group('IastToPlainEnglish chandrabindu handling', () {
    test('folds decomposed U+0310 on vowels instead of leaking the mark', () {
      const cases = <String, String>{
        'cā̐da': 'chanda',
        'mā̐': 'maa',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(
            options: const IastPlainEnglishOptions(finalA: FinalAPolicy.keep),
          ),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('preserves existing m+chandrabindu behavior', () {
      const cases = <String, String>{
        'aham̐': 'aham',
        'Om̐': 'Om',
        'm̐tra': 'mtra',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });
  });

  group('IastToPlainEnglish productive Sanskrit forms', () {
    test('handles common Sanskrit and Hindi-borrowed patterns', () {
      const cases = <String, String>{
        'śraddhā': 'shraddha',
        'kriyā': 'kriya',
        'baḷa': 'bal',
        'ā̐nanda': 'anand',
        'a̐̄nanda': 'anand',
        'ā̐nanda': 'anand',
        'upādhyāya': 'upadhyaya',
        'anugraha': 'anugraha',
        'saṃjñā': 'sangya',
        'vidyālaya': 'vidyalaya',
        'bhāratīya': 'bharatiya',
        'rājya': 'rajya',
        'kāvya': 'kavya',
        'śikṣā': 'shiksha',
        'saṃskṛti': 'sanskriti',
        'xaṇḍa': 'khand',
        'xaiva': 'khaiv',
        'qaum': 'qaum',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('folds noisy non-Indic Latin words consistently in mixed text', () {
      const cases = <String, String>{
        'façade-mantra': 'facade-mantra',
        'piñata-yajña': 'pinat-yagya',
        'São-saṃskāra': 'Sao-sanskar',
        'ñāna': 'nan',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('can configure standalone ñ rendering', () {
      expect(
        'ñāna'.toPlainEnglishFromIast(
          options: const IastPlainEnglishOptions(nya: NyaPolicy.nya),
        ),
        'nyan',
      );
      expect(
        'ñāna'.toPlainEnglishFromIast(
          options: const IastPlainEnglishOptions(nya: NyaPolicy.gna),
        ),
        'gnan',
      );
    });

    test('uses conventional gy spellings for jñ by default', () {
      const cases = <String, String>{
        'jñāna': 'gyan',
        'yajñopavīta': 'yagyopavit',
        'vijñāna': 'vigyan',
        'yajñeśvara': 'yagyeshvar',
        'jñānayoga': 'gyanayog',
        'JÑĀNAYOGA': 'GYANAYOG',
        'sarvajñātmabhāva': 'sarvagyatmabhav',
        "'jñāna'": "'gyan'",
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('still supports jñ as jn when configured', () {
      const jna = IastPlainEnglishOptions(jna: JnaPolicy.jna);

      expect('jñāna'.toPlainEnglishFromIast(options: jna), 'jnan');
      expect('yajña'.toPlainEnglishFromIast(options: jna), 'yajn');
    });
  });

  group('IastToPlainEnglish full IAST inventory', () {
    test('folds all standard precomposed IAST letters', () {
      const cases = <String, String>{
        'ā': 'a',
        'ī': 'i',
        'ū': 'u',
        'ṛ': 'ri',
        'ṝ': 'ri',
        'ḷ': 'li',
        'ḹ': 'li',
        'ṅ': 'n',
        'ñ': 'n',
        'ṇ': 'n',
        'ṭ': 't',
        'ḍ': 'd',
        'ś': 'sh',
        'ṣ': 'sh',
        'ḥ': 'h',
        'ṃ': 'm',
        'ṁ': 'm',
        'Ā': 'A',
        'Ī': 'I',
        'Ū': 'U',
        'Ṛ': 'Ri',
        'Ṝ': 'Ri',
        'Ḷ': 'Li',
        'Ḹ': 'Li',
        'Ṅ': 'N',
        'Ñ': 'N',
        'Ṇ': 'N',
        'Ṭ': 'T',
        'Ḍ': 'D',
        'Ś': 'Sh',
        'Ṣ': 'Sh',
        'Ḥ': 'H',
        'Ṃ': 'M',
        'Ṁ': 'M',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(
            options: const IastPlainEnglishOptions(finalA: FinalAPolicy.keep),
          ),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('folds decomposed IAST marks regardless of order', () {
      const cases = <String, String>{
        'ā': 'a',
        'ī': 'i',
        'ū': 'u',
        'ṛ': 'ri',
        'r̥': 'ri',
        'ṝ': 'ri',
        'ṝ': 'ri',
        'ḷ': 'li',
        'l̥': 'li',
        'ḹ': 'li',
        'ḹ': 'li',
        'ḷa': 'la',
        'ṅ': 'n',
        'ṇ': 'n',
        'ñ': 'n',
        'ṭ': 't',
        'ḍ': 'd',
        'ś': 'sh',
        'ṣ': 'sh',
        'ḥ': 'h',
        'ṁ': 'm',
        'ṃ': 'm',
        'm̃': 'm',
        'a̐': 'a',
        'ā̐': 'a',
        'a̐̄': 'a',
        'Ṛ': 'Ri',
        'R̥': 'Ri',
        'Ś': 'Sh',
        'Ṣ': 'Sh',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(
            options: const IastPlainEnglishOptions(finalA: FinalAPolicy.keep),
          ),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });
  });

  group('IastToPlainEnglish extended Devanagari-equivalent romanization', () {
    test('folds ISO-style extra vowels and consonants to plain readable ASCII',
        () {
      const cases = <String, String>{
        'ĕ': 'e',
        'Ĕ': 'E',
        'ă': 'a',
        'á': 'a',
        'à': 'a',
        'ã': 'a',
        'ê': 'e',
        'Ê': 'E',
        'ĕ': 'e',
        'é': 'e',
        'è': 'e',
        'ŏ': 'o',
        'Ŏ': 'O',
        'ŏ': 'o',
        'ó': 'o',
        'ò': 'o',
        'õ': 'o',
        'æ': 'ae',
        'Æ': 'Ae',
        'ú': 'u',
        'ù': 'u',
        'í': 'i',
        'ì': 'i',
        'oe': 'oe',
        'ōe': 'oe',
        'Ōe': 'Oe',
        'ooe': 'ooe',
        'aw': 'aw',
        'ue': 'ue',
        'ūe': 'ue',
        'uue': 'uue',
        'ṉa': 'na',
        'Ṉa': 'Na',
        'ṟa': 'ra',
        'Ṟa': 'Ra',
        'ḻa': 'la',
        'Ḻa': 'La',
        'ḳa': 'ka',
        'Ḳa': 'Ka',
        'ḵa': 'ka',
        'Ḵa': 'Ka',
        'żikr': 'zikr',
        'Żikr': 'Zikr',
        'ẓa': 'za',
        'Ẓa': 'Za',
        'ṡa': 'sa',
        'Ṡa': 'Sa',
        'ṙa': 'ra',
        'Ṙa': 'Ra',
        'qa': 'qa',
        'xa': 'kha',
        'ġa': 'ga',
        'Ġa': 'Ga',
        'ǧa': 'ga',
        'Ǧa': 'Ga',
        'za': 'za',
        'ža': 'zha',
        'Ža': 'Zha',
        'fa': 'fa',
        'ẏa': 'ya',
        'Ẏa': 'Ya',
        'gga': 'gga',
        'jja': 'jja',
        'ɗa': 'da',
        'Ɗa': 'Da',
        'ddda': 'ddda',
        'ɓa': 'ba',
        'Ɓa': 'Ba',
        'bba': 'bba',
        'ḍḍa': 'dda',
        'yya': 'yya',
        'ê̄': 'e',
        'm̐': 'm',
        'a̍': 'a',
        'a̱': 'a',
        'ʔ': '',
        'k͟ha': 'kha',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(
            options: const IastPlainEnglishOptions(finalA: FinalAPolicy.keep),
          ),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test(
        'documents ambiguous overloaded forms that cannot be auto-disambiguated',
        () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      expect('ṛta'.toPlainEnglishFromIast(options: keepA), 'rita');
      expect('ṛha'.toPlainEnglishFromIast(options: keepA), 'riha');
      expect('ṛa'.toPlainEnglishFromIast(options: keepA), 'ria');
    });

    test('supports ambiguous regional flap forms in extended mode', () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      expect('ṛa'.toPlainEnglishFromIast(options: extended), 'ra');
      expect('ṛha'.toPlainEnglishFromIast(options: extended), 'rha');
      expect('Ṛa'.toPlainEnglishFromIast(options: extended), 'Ra');
      expect('Ṛha'.toPlainEnglishFromIast(options: extended), 'Rha');
      expect('ṛta'.toPlainEnglishFromIast(options: extended), 'rita');
    });

    test(
        'keeps extended letters inside word boundaries for apostrophe stripping',
        () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      expect('ẏa\'pi'.toPlainEnglishFromIast(options: extended), 'yapi');
      expect('ža\'tra'.toPlainEnglishFromIast(options: extended), 'zhatra');
    });

    test('defaults to removing glottal stop markers for plain-English output',
        () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      expect('ʔāgama'.toPlainEnglishFromIast(options: extended), 'agama');
      expect('kʔa'.toPlainEnglishFromIast(options: extended), 'ka');
      expect('xān'.toPlainEnglishFromIast(options: extended), 'khan');
    });

    test('can render glottal stop markers as apostrophes when requested', () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
        glottalStop: GlottalStopPolicy.apostrophe,
      );

      expect('ʔāgama'.toPlainEnglishFromIast(options: extended), "'agama");
      expect('kʔa'.toPlainEnglishFromIast(options: extended), "k'a");
    });

    test(
        'covers inventory-style syllabic combinations from the extended mapping',
        () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      const cases = <String, String>{
        'kĕ': 'ke',
        'kê': 'ke',
        'kĕ': 'ke',
        'kŏ': 'ko',
        'kô': 'ko',
        'kŏ': 'ko',
        'kæ': 'kae',
        'koe': 'koe',
        'kōe': 'koe',
        'kooe': 'kooe',
        'kaw': 'kaw',
        'kue': 'kue',
        'kūe': 'kue',
        'kuue': 'kuue',
        'kṉa': 'kna',
        'kṟa': 'kra',
        'kḻa': 'kla',
        'kġa': 'kga',
        'kǧa': 'kga',
        'kža': 'kzha',
        'kẏa': 'kya',
        'kɗa': 'kda',
        'kɓa': 'kba',
        'kʔa': 'ka',
        'zha': 'zha',
        'heavyya': 'heavyya',
        'ḍa': 'da',
        'ṛhaṇa': 'rhana',
        'ṛaka': 'raka',
        'façade': 'facade',
        'piñata': 'pinata',
        'São': 'Sao',
        'naïve': 'naive',
        'œuvre': 'oeuvre',
        'Œuvre': 'Oeuvre',
        'smørrebrød': 'smorrebrod',
        'Łódź': 'Lodz',
        'straße': 'strasse',
        'Þora': 'Thora',
        'ðarma': 'darma',
        'ŋa': 'na',
        'ƞa': 'na',
        'ħa': 'ha',
        'ḫa': 'ha',
        'ẖa': 'ha',
        'ṭhā': 'tha',
        'ḏa': 'da',
        'ṯa': 'ta',
        'ṣ́a': 'sha',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: extended),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('preserves case for extended syllabic combinations', () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      const cases = <String, String>{
        'Kĕ': 'Ke',
        'Kê': 'Ke',
        'Kŏ': 'Ko',
        'Kæ': 'Kae',
        'KŌe': 'KOe',
        'KṈa': 'KNa',
        'KṞa': 'KRa',
        'KḺa': 'KLa',
        'KĠa': 'KGa',
        'KǦa': 'KGa',
        'KŽa': 'KZha',
        'KẎa': 'KYa',
        'KƊa': 'KDa',
        'KƁa': 'KBa',
        'Kʔa': 'Ka',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: extended),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('preserves all-caps tokens after multi-letter folding', () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      const cases = <String, String>{
        'KṚṢṆA': 'KRISHNA',
        'ŚRĪMADBHAGAVADGĪTĀ': 'SHRIMADBHAGAVADGITA',
        'JÑĀNAYOGA': 'GYANAYOGA',
        'OṂ': 'OM',
        'KǦAṆA': 'KGANA',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: extended),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });
  });

  group('IastToPlainEnglish support-audit matrix', () {
    test('covers documented core IAST vowels and signs', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const cases = <String, String>{
        'a': 'a',
        'ā': 'a',
        'i': 'i',
        'ī': 'i',
        'u': 'u',
        'ū': 'u',
        'e': 'e',
        'ai': 'ai',
        'o': 'o',
        'au': 'au',
        'ṛ': 'ri',
        'ṝ': 'ri',
        'ḷ': 'li',
        'ḹ': 'li',
        'ṅ': 'n',
        'ñ': 'n',
        'ṇ': 'n',
        'ṭ': 't',
        'ḍ': 'd',
        'ś': 'sh',
        'ṣ': 'sh',
        'ḥ': 'h',
        'ṃ': 'm',
        'ṁ': 'm',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: keepA),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('covers documented decomposed-mark examples', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const cases = <String, String>{
        'ṛ': 'ri',
        'r̥': 'ri',
        'ṝ': 'ri',
        'ṝ': 'ri',
        'ḷ': 'li',
        'l̥': 'li',
        'ḹ': 'li',
        'ḹ': 'li',
        'ś': 'sh',
        'ṣ': 'sh',
        'a̐': 'a',
        'ā̐': 'a',
        'a̐̄': 'a',
        'm̐': 'm',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: keepA),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('covers documented ambiguous-by-policy examples', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      expect('ṛa'.toPlainEnglishFromIast(options: keepA), 'ria');
      expect('ṛha'.toPlainEnglishFromIast(options: keepA), 'riha');
      expect('ṛa'.toPlainEnglishFromIast(options: extended), 'ra');
      expect('ṛha'.toPlainEnglishFromIast(options: extended), 'rha');
    });

    test('covers documented extended vowels and consonants', () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      const cases = <String, String>{
        'ĕ': 'e',
        'ă': 'a',
        'ê': 'e',
        'ĕ': 'e',
        'ŏ': 'o',
        'ŏ': 'o',
        'æ': 'ae',
        'oe': 'oe',
        'ōe': 'oe',
        'ooe': 'ooe',
        'aw': 'aw',
        'ue': 'ue',
        'ūe': 'ue',
        'uue': 'uue',
        'ṉ': 'n',
        'ṟ': 'r',
        'ḻ': 'l',
        'ġ': 'g',
        'ǧ': 'g',
        'ž': 'zh',
        'ẏ': 'y',
        'ɗ': 'd',
        'ɓ': 'b',
        'ʔ': '',
        'k͟ha': 'kha',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: extended),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('covers documented productive word-level examples', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const defaultCases = <String, String>{
        'Kṛṣṇa': 'Krishna',
        'yajña': 'yagya',
        'mitra': 'mitra',
        'vrata': 'vrat',
        'xaṇḍa': 'khand',
        'qaum': 'qaum',
      };

      for (final entry in defaultCases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }

      expect(
        'Rāma'.toPlainEnglishFromIast(options: keepA),
        'Rama',
      );
      expect(
        'cā̐da'.toPlainEnglishFromIast(options: keepA),
        'chanda',
      );
    });

    test('covers alternate multi-letter regional spellings explicitly', () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      const cases = <String, String>{
        'xa': 'kha',
        'ḫa': 'ha',
        'k͟ha': 'kha',
        'ḵha': 'kha',
        'ġa': 'ga',
        'ǧa': 'ga',
        'g̱a': 'ga',
        'za': 'za',
        'ža': 'zha',
        'zha': 'zha',
        'oe': 'oe',
        'o͟e': 'oe',
        'ōe': 'oe',
        'ooe': 'ooe',
        'ue': 'ue',
        'u͟e': 'ue',
        'ūe': 'ue',
        'uue': 'uue',
        'fa': 'fa',
        'ẏa': 'ya',
        'yya': 'yya',
        'gga': 'gga',
        'jja': 'jja',
        'ɗa': 'da',
        'ddda': 'ddda',
        'ɓa': 'ba',
        'bba': 'bba',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: extended),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('covers Vedic-style accent tolerance on Latin transliteration', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const cases = <String, String>{
        'á': 'a',
        'à': 'a',
        'a̍': 'a',
        'a̎': 'a',
        'a̱': 'a',
        'a̲': 'a',
        'ṛ̀': 'ri',
        'ṛ́': 'ri',
        'śànti': 'shanti',
        'agní': 'agni',
        'sṓma': 'soma',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: keepA),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('covers noisy latin-side fallback folds documented in the matrix', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const cases = <String, String>{
        'ç': 'c',
        'Ç': 'C',
        'œ': 'oe',
        'Œ': 'Oe',
        'ø': 'o',
        'Ø': 'O',
        'ł': 'l',
        'Ł': 'L',
        'ß': 'ss',
        'þ': 'th',
        'Þ': 'Th',
        'ð': 'd',
        'Ð': 'D',
        'ź': 'z',
        'Ź': 'Z',
        'ŋ': 'n',
        'Ŋ': 'N',
        'ƞ': 'n',
        'Ƞ': 'N',
        'ħ': 'h',
        'Ħ': 'H',
        'ḫ': 'h',
        'Ḫ': 'H',
        'ẖ': 'h',
        'ṯ': 't',
        'Ṯ': 'T',
        'ḏ': 'd',
        'Ḏ': 'D',
        'ḳ': 'k',
        'Ḳ': 'K',
        'ḵ': 'k',
        'Ḵ': 'K',
        'ż': 'z',
        'Ż': 'Z',
        'ẓ': 'z',
        'Ẓ': 'Z',
        'ṡ': 's',
        'Ṡ': 'S',
        'ṙ': 'r',
        'Ṙ': 'R',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: keepA),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });
  });
}
