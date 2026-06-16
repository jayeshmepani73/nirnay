// iast_to_plain_english.dart
//
// A single, comprehensive `String` extension that converts IAST
// (International Alphabet of Sanskrit Transliteration) text into a
// readable, "plain English" approximation.
//
// This file merges the ideas found across several independent drafts:
//   - A configurable options object (FinalAPolicy / JnaPolicy) instead of
//     a single boolean flag, so callers can choose scholarly, Hindi-style,
//     or a balanced "smart" output.
//   - Support for BOTH precomposed IAST characters (ā, ṛ, ṣ, ...) AND
//     decomposed combining-mark forms (a + ̄, r + ̥, s + ̣, ...), since
//     real-world text mixes both.
//   - Word-aware processing that preserves spaces, punctuation and
//     hyphenation, while making the "drop the trailing schwa" decision
//     based on each word's *original* ending (so a genuinely long final
//     'ā' is never mistaken for the droppable short 'a').
//   - Special-cased "jñ" handling (→ gy / jny / jn, configurable) since
//     this conjunct is not simply the concatenation of its parts.
//   - Contextual assimilation of anusvāra (ṃ / ṁ) to 'n' or 'm' depending
//     on the following consonant (saṃskāra → sankrita-ish, oṃ → om).
//   - Avagraha (’ ʼ ' ऽ) removal, including the "so'ham → soham" case.
//   - Optional c → ch / ch → chh expansion, matching how IAST 'c'
//     ("ch" sound) and aspirated 'ch' are usually rendered in English.
//
// NOTE: "Plain English" spelling of Sanskrit is not a single standard.
// Some words conventionally keep their final 'a' in English
// (Krishna, Dharma, Surya, Ganga) while many everyday words drop it in
// Hindi-influenced spelling (vrata → vrat, Rāma → Ram). The `smart`
// FinalAPolicy below tries to balance both using phonotactic heuristics.
// Use `FinalAPolicy.keep` for scholarly
// output, or `FinalAPolicy.drop` for aggressive Hindi-style romanization.

/// Controls how the trailing inherent short "a" (the Sanskrit schwa) is
/// handled at the end of each word.
enum FinalAPolicy {
  /// Never remove a trailing short "a".
  /// Rāma → Rama, vrata → vrata, Kṛṣṇa → Krishna
  keep,

  /// Always remove a trailing short "a" that follows a consonant.
  /// Rāma → Ram, vrata → vrat, Kṛṣṇa → Krishn
  drop,

  /// Balanced, "practical Indian-English" style (default):
  /// vrata → vrat, Rāma → Ram, Śiva → Shiv, Lakṣmaṇa → Lakshman,
  /// but Kṛṣṇa → Krishna and Sūrya → Surya are kept natural-looking
  /// via phonotactic heuristics.
  smart,
}

/// Controls how the "jñ" conjunct (e.g. jñāna, yajña) is rendered.
enum JnaPolicy {
  /// jñāna → gyana, yajña → yagya  (most common spoken/Hindi spelling)
  gya,

  /// jñāna → jnyana, yajña → yajnya
  jnya,

  /// jñāna → jnana, yajña → yajna
  jna,
}

/// Controls how broadly Latin transliteration variants are interpreted.
enum RomanizationProfile {
  /// Interpret the input as classical Sanskrit IAST first. This is the
  /// safest mode for scholarly Sanskrit transliteration.
  strictIast,

  /// Accept a broader Indic/ISO-style Latin inventory, including some
  /// regional forms that are not part of classical IAST.
  extendedIndic,
}

/// Controls how the glottal-stop symbol `ʔ` is rendered.
enum GlottalStopPolicy {
  /// Drop the symbol entirely for cleaner plain-English output.
  remove,

  /// Render the symbol as an ASCII apostrophe.
  apostrophe,
}

/// Tunable options for [IastToPlainEnglish.toPlainEnglishFromIast].
class IastPlainEnglishOptions {
  const IastPlainEnglishOptions({
    this.finalA = FinalAPolicy.smart,
    this.jna = JnaPolicy.gya,
    this.profile = RomanizationProfile.strictIast,
    this.glottalStop = GlottalStopPolicy.remove,
    this.convertCToCh = true,
    this.assimilateAnusvara = true,
    this.removeAvagraha = true,
    this.collapseWhitespace = false,
    this.keepFinalAForWords = const {},
  });

  /// How to handle the trailing inherent "a". See [FinalAPolicy].
  final FinalAPolicy finalA;

  /// How to render the "jñ" conjunct. See [JnaPolicy].
  final JnaPolicy jna;

  /// Whether to stay strict to Sanskrit IAST or accept broader Indic
  /// Romanization variants. See [RomanizationProfile].
  final RomanizationProfile profile;

  /// How to render the glottal-stop symbol `ʔ`.
  final GlottalStopPolicy glottalStop;

  /// IAST "c" is pronounced like English "ch" (candra → chandra).
  /// When true, plain "c" becomes "ch" and an existing "ch" (the
  /// aspirated affricate) becomes "chh" so the two stay distinguishable.
  final bool convertCToCh;

  /// Assimilate anusvāra (ṃ / ṁ) to 'n' or 'm' based on the following
  /// consonant, e.g. saṃkalpa → sankalpa, saṃskāra → sanskara,
  /// Siṃha → Sinha, oṃ → om.
  final bool assimilateAnusvara;

  /// Strip avagraha marks (’ ‘ ʼ ʹ ऽ) and apostrophes between letters,
  /// e.g. so'ham → soham.
  final bool removeAvagraha;

  /// Collapse runs of whitespace into single spaces and trim the result.
  final bool collapseWhitespace;

  /// Optional caller-supplied overrides for [FinalAPolicy.smart]. The
  /// default algorithm is rule-based; this set exists only if a caller
  /// wants to force particular conventional spellings.
  final Set<String> keepFinalAForWords;
}

extension IastToPlainEnglish on String {
  /// Converts an IAST string to a readable, plain-English approximation.
  ///
  /// ```dart
  /// 'Kṛṣṇa'.toPlainEnglishFromIast();                  // 'Krishna'
  /// 'vrata'.toPlainEnglishFromIast();                  // 'vrat'
  /// 'Hare Kṛṣṇa, Rāma-Rāma!'.toPlainEnglishFromIast(); // 'Hare Krishna, Ram-Ram!'
  /// 'Rāma'.toPlainEnglishFromIast(
  ///   options: const IastPlainEnglishOptions(finalA: FinalAPolicy.keep),
  /// ); // 'Rama'
  /// ```
  String toPlainEnglishFromIast({
    IastPlainEnglishOptions options = const IastPlainEnglishOptions(),
  }) {
    return _IastPlainEnglish.convert(this, options);
  }
}

/// Implementation details. Kept private to avoid polluting the global
/// namespace; access everything through [IastToPlainEnglish].
class _IastPlainEnglish {
  _IastPlainEnglish._();

  // Matches a run of Latin letters that may make up an IAST word,
  // including precomposed diacritics (Latin-1 Supplement, Latin
  // Extended-A, Latin Extended Additional) and decomposed combining
  // marks (U+0300-U+036F). Everything else (spaces, punctuation,
  // digits) is left untouched.
  // Apostrophe / avagraha characters that are simply dropped.
  static final RegExp _avagrahaChars = RegExp(r"[ऽ’‘ʼʹ]");

  // A plain ASCII apostrophe sitting *between two IAST letters* is an
  // avagraha too (so'ham → soham); a leading/trailing one is left alone
  // since it's more likely to be a real quotation mark.
  static final RegExp _innerApostrophe = RegExp(
    r"([A-Za-z\u00C0-\u00FF\u0100-\u024F\u0250-\u02FF\u1E00-\u1EFF])'(?=[A-Za-z\u00C0-\u00FF\u0100-\u024F\u0250-\u02FF\u1E00-\u1EFF])",
  );

  static const Set<String> _vowels = {'a', 'e', 'i', 'o', 'u'};

  /// Private-use placeholders used to keep the "ch → chh" / "c → ch"
  /// expansion from re-matching its own output.
  static const String _phChh = '\uE010';
  static const String _phChhCap = '\uE011';
  static const String _phChhAll = '\uE012';

  static String convert(String input, IastPlainEnglishOptions options) {
    if (input.isEmpty) return input;

    var text = input;

    if (options.removeAvagraha) {
      text = text.replaceAll(_avagrahaChars, '');
      text = text.replaceAllMapped(_innerApostrophe, (m) => m.group(1)!);
    }

    final buf = StringBuffer();
    final runes = text.runes.toList();
    var i = 0;
    while (i < runes.length) {
      final rune = runes[i];
      if (_isLatinRune(rune)) {
        final start = i;
        i += 1;
        while (i < runes.length && _isLatinRune(runes[i])) {
          i += 1;
        }
        final token = String.fromCharCodes(runes.sublist(start, i));
        buf.write(_convertLatinWord(token, options));
        continue;
      }
      buf.write(String.fromCharCode(rune));
      i += 1;
    }
    text = buf.toString();

    if (options.collapseWhitespace) {
      text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    return text;
  }

  static bool _isLatinRune(int rune) =>
      (rune >= 0x41 && rune <= 0x5A) ||
      (rune >= 0x61 && rune <= 0x7A) ||
      (rune >= 0x00C0 && rune <= 0x00FF) ||
      (rune >= 0x0100 && rune <= 0x024F) ||
      (rune >= 0x0250 && rune <= 0x02FF) ||
      (rune >= 0x1E00 && rune <= 0x1EFF) ||
      (rune >= 0x0300 && rune <= 0x036F);

  /// Converts a single IAST "word" (a maximal run of letters/diacritics).
  static String _convertLatinWord(
    String word,
    IastPlainEnglishOptions options,
  ) {
    if (word.isEmpty) return word;

    final isAllUpper = _isAllUpperWord(word);

    // Decide *now*, before any folding, whether this word ends in a
    // genuinely short "a"/"A" (as opposed to a long "ā"/"Ā" or a
    // decomposed "a" + combining macron, both of which end in a
    // combining mark, not a bare 'a'/'A').
    final lastChar = word[word.length - 1];
    final endsInShortA = lastChar == 'a' || lastChar == 'A';

    var w = word;

    // 0. Normalize broader Indic Romanization variants before Sanskrit-
    // specific handling. Strict IAST leaves the input untouched here.
    w = _applyRomanizationProfile(w, options.profile);

    // 1. "jñ" is a special conjunct, not just j + ñ.
    w = _applyJna(w, options.jna);

    // 2. Anusvāra/candrabindu assimilation (needs the *following*
    //    consonant, so it must run before that consonant is folded).
    if (options.assimilateAnusvara) {
      w = _resolveAnusvara(w);
    } else {
      w = w.replaceAll(RegExp('[ṃṁ]'), 'm').replaceAll(RegExp('[ṂṀ]'), 'M');
    }

    // 3. c → ch / ch → chh (IAST "c" sounds like English "ch").
    if (options.convertCToCh) {
      w = _expandC(w);
    }

    // 4. Fold all remaining IAST letters (precomposed + decomposed) to
    //    their plain-English equivalents.
    w = _foldLetters(w, options.glottalStop);

    // 5. Trailing-schwa handling, based on the *original* word ending.
    if (options.finalA != FinalAPolicy.keep && endsInShortA) {
      w = _applyFinalARule(w, options);
    }

    if (isAllUpper) {
      w = w.toUpperCase();
    }

    return w;
  }

  static bool _isAllUpperWord(String word) {
    var casedCount = 0;
    var upperCount = 0;

    for (final rune in word.runes) {
      if (_isCombiningMark(rune)) continue;
      final ch = String.fromCharCode(rune);
      final upper = ch.toUpperCase();
      final lower = ch.toLowerCase();
      if (upper == lower) continue;
      casedCount += 1;
      if (ch == upper) upperCount += 1;
    }

    return casedCount > 1 && casedCount == upperCount;
  }

  // ---------------------------------------------------------------------
  // Romanization profile handling
  // ---------------------------------------------------------------------

  static String _applyRomanizationProfile(
    String word,
    RomanizationProfile profile,
  ) {
    word = word
        // Default practical policy: x is treated as the kh sound in
        // plain-English output. q is preserved as q.
        .replaceAllMapped(RegExp(r'x'), (_) => 'kh')
        .replaceAllMapped(RegExp(r'X'), (_) => 'Kh');

    if (profile == RomanizationProfile.strictIast) return word;

    return word
        // Extended flap notation for ड़ / ढ़ in broader Indic romanization.
        .replaceAllMapped(RegExp(r'ṛh(?=[aāiīuūeêĕoôŏy])'), (_) => 'rh')
        .replaceAllMapped(RegExp(r'Ṛh(?=[aāiīuūeêĕoôŏy])'), (_) => 'Rh')
        .replaceAllMapped(RegExp(r'ṛ(?=[aāiīuūeêĕoôŏy])'), (_) => 'r')
        .replaceAllMapped(RegExp(r'Ṛ(?=[aāiīuūeêĕoôŏy])'), (_) => 'R');
  }

  // ---------------------------------------------------------------------
  // jñ handling
  // ---------------------------------------------------------------------

  static String _applyJna(String word, JnaPolicy policy) {
    late final Map<String, String> reps;
    switch (policy) {
      case JnaPolicy.gya:
        reps = const {
          'jñ': 'gy',
          'Jñ': 'Gy',
          'JÑ': 'GY',
          'jÑ': 'gy',
          'jn\u0303': 'gy',
          'Jn\u0303': 'Gy',
          'JN\u0303': 'GY',
        };
        break;
      case JnaPolicy.jnya:
        reps = const {
          'jñ': 'jny',
          'Jñ': 'Jny',
          'JÑ': 'JNY',
          'jÑ': 'jny',
          'jn\u0303': 'jny',
          'Jn\u0303': 'Jny',
          'JN\u0303': 'JNY',
        };
        break;
      case JnaPolicy.jna:
        reps = const {
          'jñ': 'jn',
          'Jñ': 'Jn',
          'JÑ': 'JN',
          'jÑ': 'jn',
          'jn\u0303': 'jn',
          'Jn\u0303': 'Jn',
          'JN\u0303': 'JN',
        };
        break;
    }
    for (final e in reps.entries) {
      word = word.replaceAll(e.key, e.value);
    }
    return word;
  }

  // ---------------------------------------------------------------------
  // Anusvāra / candrabindu assimilation
  // ---------------------------------------------------------------------

  // Matches an anusvāra/candrabindu (precomposed ṃ ṁ Ṃ Ṁ, or a decomposed
  // "m"/"M" + dot-above/dot-below/tilde-above) optionally followed by the
  // next letter, which is consumed (and re-emitted) so its class can be
  // inspected.
  static final RegExp _anusvaraPattern = RegExp(
    r'([mM](?:\u0307|\u0323|\u0310)|[ṃṁṂṀ])(.)?',
  );

  static String _resolveAnusvara(String word) {
    return word.replaceAllMapped(_anusvaraPattern, (m) {
      final marker = m.group(1)!;
      final next = m.group(2);
      final isUpper =
          marker == marker.toUpperCase() && marker != marker.toLowerCase();
      final nasal = isUpper
          ? _anusvaraNasal(next).toUpperCase()
          : _anusvaraNasal(next).toLowerCase();
      return nasal + (next ?? '');
    });
  }

  /// Returns 'n' or 'N'/'m' or 'M' depending on the consonant class of
  /// [next] (case of the returned letter mirrors [next] when possible,
  /// but callers normalize case afterward).
  static String _anusvaraNasal(String? next) {
    if (next == null) return 'm'; // word-final anusvāra: oṃ → om
    final lower = next.toLowerCase();

    const velarsPalatalsRetroflexesDentals = {
      'k',
      'g',
      'c',
      'j',
      'ṭ',
      'ḍ',
      't',
      'd',
      'n',
      'ṇ',
      'ṅ',
      'ñ',
    };
    const labials = {'p', 'b', 'm'};
    const sibilantsAndSemivowels = {'ś', 'ṣ', 's', 'h', 'y', 'v'};

    if (velarsPalatalsRetroflexesDentals.contains(lower)) return 'n';
    if (labials.contains(lower)) return 'm';
    if (sibilantsAndSemivowels.contains(lower)) return 'n';
    // Vowels, r, l, or anything else → default to 'm' (e.g. oṃ → om).
    return 'm';
  }

  // ---------------------------------------------------------------------
  // c → ch / ch → chh
  // ---------------------------------------------------------------------

  static String _expandC(String word) {
    var w = word;
    // Protect existing "ch"/"Ch"/"CH" so it isn't re-matched below.
    w = w
        .replaceAll('ch', _phChh)
        .replaceAll('Ch', _phChhCap)
        .replaceAll('CH', _phChhAll);
    // Plain IAST "c" sounds like English "ch".
    w = w.replaceAllMapped(RegExp('[cC]'), (m) => m[0] == 'C' ? 'Ch' : 'ch');
    // Restore the protected aspirated form as "chh".
    w = w
        .replaceAll(_phChh, 'chh')
        .replaceAll(_phChhCap, 'Chh')
        .replaceAll(_phChhAll, 'CHH');
    return w;
  }

  // ---------------------------------------------------------------------
  // Letter folding (precomposed + decomposed IAST → plain ASCII)
  // ---------------------------------------------------------------------

  static bool _isCombiningMark(int rune) => rune >= 0x0300 && rune <= 0x036F;

  static String _foldLetters(String word, GlottalStopPolicy glottalStop) {
    final runes = word.runes.toList();
    final buf = StringBuffer();
    var i = 0;
    while (i < runes.length) {
      final base = String.fromCharCode(runes[i]);
      i += 1;
      final marks = <int>[];

      while (i < runes.length && _isCombiningMark(runes[i])) {
        marks.add(runes[i]);
        i += 1;
      }

      buf.write(_foldMarkedBase(base, marks, glottalStop));
    }
    return buf.toString();
  }

  /// Folds a base character plus any following combining marks as a single
  /// unit so decomposed IAST remains stable regardless of mark order.
  static String _foldMarkedBase(
    String base,
    List<int> marks,
    GlottalStopPolicy glottalStop,
  ) {
    if (marks.isEmpty) return _foldPrecomposed(base, glottalStop);

    final foldedBase = _foldPrecomposed(base, glottalStop);
    final lower = foldedBase.toLowerCase();
    final isUpper = foldedBase == foldedBase.toUpperCase() &&
        foldedBase != foldedBase.toLowerCase();
    final markSet = marks.toSet();
    final hasDotBelow = markSet.contains(0x0323);
    final hasRingBelow = markSet.contains(0x0325);
    final hasDotAbove = markSet.contains(0x0307);
    final hasAcute = markSet.contains(0x0301);
    final hasNasal = markSet.contains(0x0303) || markSet.contains(0x0310);

    String? out;

    if (_vowels.contains(lower)) {
      out = lower;
      if (hasNasal) out = '$out' 'n';
    } else {
      switch (lower) {
        case 'r':
          if (hasDotBelow || hasRingBelow) out = 'ri';
          break;
        case 'l':
          if (hasDotBelow || hasRingBelow) out = 'li';
          break;
        case 's':
          if (hasAcute || hasDotBelow) out = 'sh';
          break;
        case 't':
          if (hasDotBelow) out = 't';
          break;
        case 'd':
          if (hasDotBelow) out = 'd';
          break;
        case 'n':
          if (hasDotAbove || hasDotBelow || hasNasal) out = 'n';
          break;
        case 'h':
          if (hasDotBelow) out = 'h';
          break;
        case 'm':
          if (hasDotAbove || hasDotBelow || hasNasal) out = 'm';
          break;
      }
    }

    if (out == null) {
      // Unknown combining sequences degrade to the folded base rather than
      // leaking raw marks into a "plain English" output string.
      out = _foldPrecomposed(base, glottalStop);
    }
    return _matchCase(isUpper, out);
  }

  static String _matchCase(bool isUpper, String lower) {
    if (!isUpper || lower.isEmpty) return lower;
    return lower[0].toUpperCase() + lower.substring(1);
  }

  /// Folds a single precomposed IAST character. Anything not recognized
  /// (plain ASCII letters, already-handled anusvāra, etc.) passes through
  /// unchanged.
  static String _foldPrecomposed(String ch, GlottalStopPolicy glottalStop) {
    switch (ch) {
      case 'ā':
        return 'a';
      case 'Ā':
        return 'A';
      case 'ī':
        return 'i';
      case 'Ī':
        return 'I';
      case 'ū':
        return 'u';
      case 'Ū':
        return 'U';
      case 'Ă':
      case 'À':
      case 'Á':
      case 'Â':
      case 'Ã':
      case 'Ä':
      case 'Å':
        return 'A';
      case 'ă':
      case 'à':
      case 'á':
      case 'â':
      case 'ã':
      case 'ä':
      case 'å':
        return 'a';
      case 'Æ':
      case 'Ǣ':
        return 'Ae';
      case 'Œ':
        return 'Oe';
      case 'æ':
      case 'ǣ':
        return 'ae';
      case 'œ':
        return 'oe';
      case 'Ĕ':
      case 'Ě':
      case 'Ē':
      case 'È':
      case 'É':
      case 'Ê':
      case 'Ë':
        return 'E';
      case 'ĕ':
      case 'ě':
      case 'ē':
      case 'è':
      case 'é':
      case 'ê':
      case 'ë':
        return 'e';
      case 'Ì':
      case 'Í':
      case 'Î':
      case 'Ï':
        return 'I';
      case 'ì':
      case 'í':
      case 'î':
      case 'ï':
        return 'i';
      case 'Ō':
      case 'Ŏ':
      case 'Ò':
      case 'Ó':
      case 'Ô':
      case 'Õ':
      case 'Ö':
      case 'Ø':
        return 'O';
      case 'ŏ':
      case 'ò':
      case 'ó':
      case 'ô':
      case 'õ':
      case 'ö':
      case 'ō':
      case 'ø':
        return 'o';
      case 'Ù':
      case 'Ú':
      case 'Û':
      case 'Ü':
        return 'U';
      case 'ù':
      case 'ú':
      case 'û':
      case 'ü':
        return 'u';

      case 'ṛ':
        return 'ri';
      case 'Ṛ':
        return 'Ri';
      case 'ṝ':
        return 'ri';
      case 'Ṝ':
        return 'Ri';
      case 'ḷ':
        return 'li';
      case 'Ḷ':
        return 'Li';
      case 'ḹ':
        return 'li';
      case 'Ḹ':
        return 'Li';

      case 'ṅ':
        return 'n';
      case 'Ṅ':
        return 'N';
      case 'ŋ':
        return 'n';
      case 'Ŋ':
        return 'N';
      case 'ƞ':
        return 'n';
      case 'Ƞ':
        return 'N';
      case 'ñ':
        return 'n';
      case 'Ñ':
        return 'N';
      case 'ṇ':
        return 'n';
      case 'Ṇ':
        return 'N';
      case 'ṉ':
        return 'n';
      case 'Ṉ':
        return 'N';
      case 'ṙ':
        return 'r';
      case 'Ṙ':
        return 'R';
      case 'ç':
        return 's';
      case 'Ç':
        return 'S';
      case 'ł':
        return 'l';
      case 'Ł':
        return 'L';
      case 'ß':
        return 'ss';
      case 'þ':
        return 'th';
      case 'Þ':
        return 'Th';
      case 'ð':
        return 'd';
      case 'Ð':
        return 'D';

      case 'ṭ':
        return 't';
      case 'Ṭ':
        return 'T';
      case 'ṯ':
        return 't';
      case 'Ṯ':
        return 'T';
      case 'ḳ':
        return 'k';
      case 'Ḳ':
        return 'K';
      case 'ḍ':
        return 'd';
      case 'Ḍ':
        return 'D';
      case 'ḏ':
        return 'd';
      case 'Ḏ':
        return 'D';

      case 'ś':
        return 'sh';
      case 'Ś':
        return 'Sh';
      case 'ṣ':
        return 'sh';
      case 'Ṣ':
        return 'Sh';
      case 'ṡ':
        return 's';
      case 'Ṡ':
        return 'S';
      case 'ž':
        return 'zh';
      case 'Ž':
        return 'Zh';
      case 'ź':
        return 'z';
      case 'Ź':
        return 'Z';
      case 'ẓ':
        return 'z';
      case 'Ẓ':
        return 'Z';
      case 'ẏ':
        return 'y';
      case 'Ẏ':
        return 'Y';
      case 'ḻ':
        return 'l';
      case 'Ḻ':
        return 'L';
      case 'ṟ':
        return 'r';
      case 'Ṟ':
        return 'R';
      case 'ġ':
      case 'ǧ':
        return 'g';
      case 'Ġ':
      case 'Ǧ':
        return 'G';
      case 'ɓ':
        return 'b';
      case 'Ɓ':
        return 'B';
      case 'ɗ':
        return 'd';
      case 'Ɗ':
        return 'D';

      case 'ḥ':
        return 'h';
      case 'Ḥ':
        return 'H';
      case 'ħ':
      case 'ḫ':
      case 'ẖ':
        return 'h';
      case 'Ħ':
      case 'Ḫ':
      case 'H̱':
        return 'H';

      // Anusvāra/candrabindu safety net (normally already resolved by
      // _resolveAnusvara, but kept for assimilateAnusvara: false).
      case 'ṃ':
        return 'm';
      case 'Ṃ':
        return 'M';
      case 'ṁ':
        return 'm';
      case 'Ṁ':
        return 'M';
      case 'ʔ':
        return switch (glottalStop) {
          GlottalStopPolicy.remove => '',
          GlottalStopPolicy.apostrophe => "'",
        };

      default:
        return ch;
    }
  }

  // ---------------------------------------------------------------------
  // Trailing schwa ("inherent a") handling
  // ---------------------------------------------------------------------

  static String _applyFinalARule(String word, IastPlainEnglishOptions options) {
    if (word.length <= 2) return word;

    final lower = word.toLowerCase();
    if (!lower.endsWith('a')) return word;

    final beforeA = lower[lower.length - 2];
    if (_vowels.contains(beforeA))
      return word; // e.g. ...aa, ...ea — leave alone

    if (options.finalA == FinalAPolicy.drop) {
      return word.substring(0, word.length - 1);
    }

    // FinalAPolicy.smart
    if (options.keepFinalAForWords.contains(lower)) return word;

    // Productive glide endings usually keep the final schwa in plain
    // English spellings: yajña -> yagya, vākya -> vakya, putrāya -> putraya.
    if (lower.endsWith('ya')) return word;

    // Aspirated endings are usually awkward when the final schwa is dropped:
    // brahma -> brahma, nigraha -> nigraha, aśvattha -> ashvattha.
    if (lower.endsWith('ha')) return word;

    final withoutA = word.substring(0, word.length - 1);
    if (_leavesAwkwardFinalCluster(withoutA)) return word;

    return withoutA;
  }

  static bool _leavesAwkwardFinalCluster(String word) {
    final normalized = _normalizeFinalCluster(word.toLowerCase());
    final lastVowel = normalized.lastIndexOf(RegExp(r'[aeiou]'));
    final suffix =
        lastVowel >= 0 ? normalized.substring(lastVowel + 1) : normalized;

    if (suffix.length <= 1) return false;

    if (suffix.length >= 3) return true;

    const badTwoUnitSuffixes = {
      'tr',
      'dr',
      'gy',
      'kr',
      'gr',
      'jr',
      'rm',
      'hm',
      'ng',
      'ry',
      'ly',
      'ny',
      'my',
      'sv',
      'dv',
      'tv',
      'pn',
      'bn',
      'kn',
      'gn',
      'km',
      'gm',
      'pm',
      'bm',
      'tm',
      'dm',
      'dD',
      'hX',
    };

    if (badTwoUnitSuffixes.contains(suffix)) return true;

    if (RegExp(r'[CKSDTGHPBX][mnlrvy]$').hasMatch(suffix)) return true;

    return false;
  }

  static String _normalizeFinalCluster(String word) {
    return word
        .replaceAll('ksh', 'K')
        .replaceAll('chh', 'H')
        .replaceAll('ch', 'C')
        .replaceAll('sh', 'S')
        .replaceAll('gh', 'G')
        .replaceAll('dh', 'D')
        .replaceAll('th', 'T')
        .replaceAll('ph', 'P')
        .replaceAll('bh', 'B')
        .replaceAll('kh', 'X');
  }
}

// ===========================================================================
// Demo / smoke test
// ===========================================================================
void main() {
  const samples = <String>[
    // ---------- BASIC EXAMPLES ----------
    'Kṛṣṇa',
    'Śiva',
    'Rāma',
    'vrata',
    'jñāna',
    'yajña',
    'kṣetra',
    'Gaṅgā',
    'Śrīmad Bhāgavatam',
    'saṃskāra',
    'saṃkalpa',
    'Saṃskṛta',
    'Siṃha',
    'Pāṇḍava',
    'Lakṣmaṇa',
    'Hṛṣīkeśa',
    'pañcāṅga',
    'candra',
    'Kathā',
    'Pūjā',
    'Māyā',
    'Aśvattha',
    'Sūrya',
    'Dharma',
    'oṃ',
    'ṛṣi',
    "so'ham",
    'Hare Kṛṣṇa, Rāma-Rāma!',
    'Kr̥ṣṇa',

    // ---------- LOWERCASE / ADDITIONAL VARIANT FORMS ----------
    'rāma',
    'kṛṣṇa',
    'śiva',
    'lakṣmaṇa',
    'saṃskṛta',
    'Aum',
    'baḷa',
    'dharma-kṣetra',
    'qaumī ġazal faḍa',
    'awśika',
    'uueśa',
    'oṃ namaḥ śivāya',

    // ---------- VISARGA & ANUSVĀRA EDGE CASES ----------
    'duḥkha',
    'antaḥkaraṇa',
    'niḥśvāsa',
    'duḥśāsana',
    'saṃsāra',
    'saṃyoga',
    'saṃvāda',
    'siṃha',
    'saṃhitā',
    'aṃśa',
    'saṃśaya',
    'saṅkalpa',
    'sañcaya',
    'khaṇḍa',
    'daṇḍa',

    // ---------- COMPLEX CONJUNCTS ----------
    'sattva',
    'tattva',
    'mahattva',
    'buddhi',
    'śuddhi',
    'mantra',
    'yantra',
    'kārtikeya',
    'mūrti',
    'kīrtana',
    'prakṛti',
    'vikrama',
    'cakra',
    'vajra',
    'agra',
    'nigraha',
    'pratiṣṭhā',
    'adhiṣṭhāna',
    'niṣṭhā',
    'utkṣepa',
    'saṅkṣepa',
    'sākṣī',
    'dīkṣā',
    'mokṣa',
    'vṛkṣa',
    'pakṣa',
    'sūkṣma',
    'tīkṣṇa',
    'dhyāna',
    'adhyāya',
    'madhya',
    'vidyā',
    'uddyoga',
    'paryaṅka',
    'ārya',
    'kārya',
    'vīrya',
    'sva',
    'svara',
    'svapna',
    'śvāsa',
    'īśvara',
    'aiśvarya',
    'dhvaja',
    'pakva',
    'vākya',
    'satya',
    'nitya',
    'mṛtyu',
    'bhrātṛ',
    'pitṛ',
    'mātṛ',
    'dātṛ',
    'bhrātr̥',
    'mitra',
    'citra',
    'putra',
    'rāṣṭra',
    'śāstra',
    'astra',
    'yajñopavīta',
    'vijñāna',
    'ājñā',
    'prājña',
    'yajñeśvara',
    'jñātṛ',

    // ---------- ASPIRATED CONSONANT CLUSTERS ----------
    'agni',
    'vighna',
    'cihna',
    'brāhmaṇa',
    'brahman',
    'vahni',
    'jihvā',
    'gṛhṇa',
    'uṣṇa',
    'viṣṇu',
    'vaiṣṇava',
    'kārtsnya',
    'autsukya',
    'mātsarya',

    // ---------- SPECIAL VOWEL COMBINATIONS ----------
    'gau',
    'nau',
    'vai',
    'kau',
    'aupaniṣada',
    'aihikā',
    'audārya',
    'ṛṇam',
    'ṝṇa',
    'ḷkāra',
    'ḹkāra',
    'ṛtam',
    'ṛddhi',
    'ṛṣabha',
    'kḷpta',
    'dṛṣṭi',
    'sṛṣṭi',
    'vṛddha',

    // ---------- CHANDRABINDU ----------
    'cā̐da',
    'mā̐',

    // ---------- AVAGRAHA ----------
    "te'pi",
    "sa'pi",
    "sā'dhvī",
    "tathā'pi",
    "cā'haṁ",

    // ---------- COMPOUNDS & PHRASES ----------
    'ŚrīmadBhagavadGītā',
    'saccidānanda',
    'sadānanda',
    'paramānanda',
    'brahmānanda',
    'RādhāKṛṣṇa',
    'ŚivaLiṅga',
    'nārāyaṇa',
    'nārāyaṇīya',
    'mahābhārata',
    'rāmāyaṇa',
    'vālmīki',
    'vyāsa',
    'pārvatī',
    'gaṇapati',
    'gaṇeśa',
    'durgā',
    'kālī',
    'sarasvatī',
    'lakṣmī',
    'pārvatīpati',
    'umāmaheśvara',
    'nandikeśvara',
    'viśvanātha',
    'jagannātha',
    'raghunātha',
    'sītārāma',
    'rādhāramaṇa',
    'govinda',
    'gopāla',
    'mādhava',
    'keśava',
    'vāsudeva',
    'sarvottama',
    'nirguṇa',
    'saguṇa',
    'nirākāra',
    'sākāra',
    'nirvikalpa',
    'savikalpa',
    'aham',
    'aham̐',
    'brahma',
    'brahmā',
    'brahmaṇe',
    'brahmaṇaḥ',
    'ātma',
    'ātmanaḥ',
    'paramātma',
    'paramātmā',
    'jīvātma',
    'jīvātmā',

    // ---------- NUMBERS / SPECIAL ----------
    'Om̐',
    'Oṁ',
    'oṁ',
    'śrīḥ',
    'guruḥ',
    'bhagavān',
    'mahān',
    'rājan',
    'ātman',

    // ---------- VERY LONG WORDS ----------
    'antaryāmitva',
    'vyavahārika',
    'pāramārthika',
    'ādhidaivika',
    'ādhibhautika',
    'ādhyātmika',
    'prātibhāsika',
    'vaiśeṣika',
    'sāṅkhyayoga',
    'aṣṭāṅgayoga',
    'haṭhayoga',
    'rājayoga',
    'karmayoga',
    'bhaktiyoga',
    'jñānayoga',
    'dhyānayoga',
    'prāṇāyāma',
    'pratyāhāra',
    'dhāraṇā',
    'samādhi',
    'samādhī',

    // ---------- DECLINED FORMS ----------
    'putrāya',
    'putrasya',
    'putreṇa',
    'putrebhyaḥ',
    'putrāṇām',
    'putreṣu',
    'nadyām',
    'nadyāḥ',
    'gurave',
    'guroḥ',
    'munayaḥ',
    'munīnām',
    'munibhiḥ',
    'phalam',
    'phalāni',
    'phaleṣu',

    // ---------- DECOMPOSED UNICODE (NFD) ----------
    // Note: these may look identical to NFC forms above but differ in code units
    'Śiva', // decomposed Ś
    'Rāma', // decomposed ā
    'śānti', // fully decomposed
    'kr̥ṣṇa', // lowercase decomposed

    // ---------- MIXED CONTENT ----------
    'Kṛṣṇa said "namaste" to Arjuna',
    '123 Kṛṣṇa 456',
    'Kṛṣṇa\nRāma',
    '  Śiva   ',
    '',
    'a',
    'ā',

    // ---------- ULTIMATE EDGE CASES ----------
    'kṛtsna',
    'tryambaka',
    'sāṁkhya',
    'sāṃkhya',
    'Upaniṣad',
    'upaniṣat',
    'jagat',
    'vāri',
    'madhu',
    'manāṁsi',
    'havīṁṣi',
    'ekādaśa',
    'dvādaśa',
    'trayodaśa',
    'caturdaśa',
    'pañcadaśa',
    'ṣoḍaśa',
    'saptadaśa',
    'aṣṭādaśa',
    'ūnaviṃśati',
    'viṃśati',
    'triṃśat',
    'catvāriṃśat',
    'pañcāśat',
    'ṣaṣṭi',
    'saptati',
    'aśīti',
    'navati',
    'śatam',
    'sahasram',
    'ayutam',
    'niyutam',
    'prayutam',
    'koṭi',

    // ---------- COMMON MANTRA ENDINGS ----------
    'namaḥ',
    'svāhā',
    'vaṣaṭ',
    'svadhā',
    'oṁ namaḥ śivāya',
    'oṁ namo nārāyaṇāya',
    'hariḥ oṁ',
    'śāntiḥ śāntiḥ śāntiḥ',

    // ---------- SANSKRIT / HINDI-BORROWED FORMS ----------
    'śraddhā',
    'kriyā',
    'upādhyāya',
    'anugraha',
    'saṃjñā',
    'vidyālaya',
    'bhāratīya',
    'rājya',
    'kāvya',
    'śikṣā',
    'śikṣaka',
    'saṃskṛti',
    'bhakti',
    'śakti',
    'mahimā',
    'udyoga',
    'tyāga',
    'upayoga',

    // ---------- EXTENDED INDIC / ISO-STYLE VOWEL FORMS ----------
    'ĕka',
    'ăgama',
    'êka',
    'ĕkānta',
    'ŏjas',
    'ŏmka',
    'kævalya',
    'koeśa',
    'kōeśvara',
    'kooeśa',
    'kawśika',
    'kueśa',
    'kūeśa',
    'kuueśa',
    'ê̄śa',
    'ā̂tman',
    'a̍gni',
    'a̎nna',
    'a̱tman',
    'a̲nanta',

    // Decomposed equivalents of some vowel forms
    'ăgama',
    'ĕkānta',
    'ŏmka',

    // ---------- EXTENDED INDIC / ISO-STYLE CONSONANT FORMS ----------
    'ṉāda',
    'ṟāja',
    'ḻīlā',
    'ġaṇa',
    'ǧana',
    'žaṭa',
    'ẏajña',
    'ʔāgama',
    'ɗaṇḍa',
    'ɓakti',
    'k͟haṇḍa',
    'xaṇḍa',
    'ḫāna',
    'ƞaṭa',
    'ŋaṇa',
    'ħaṭha',
    'ẖara',
    'ḏharma',
    'ṯīkā',
    'ḳarma',
    'ẓamāna',
    'ṡakti',
    'ṙṣi',
    'ḍḍa',
    'yyaśa',
    'ggaṇa',
    'jjaṭa',

    // ---------- DECOMPOSED / REORDERED COMBINING-MARK EDGE CASES ----------
    'ṝṣi',
    'ḹka',
    'ṣ́akti',
    'śaṅkara',
    'ñāna',
    'ṁaṅgala',
    'ṃ̄',
    'ā̐nanda',
    'a̐̄nanda',
    'ōṃkāra',
    'ḥṛdaya',
    'ḵṣetra',
    'g̱aṇeśa',
    'żikr',

    // Extra decomposed/reordered variants from other arrays
    'ṝṣi',
    'ṝṣi',
    'ḹka',
    'ḹka',
    'ṣ́akti',
    'śaṅkara',
    'ñāna',
    'ṁaṅgala',
    'ṃ̄',
    'ā̐nanda',
    'ōṃkāra',
    'ḥṛdaya',
    'ḵṣetra',
    'żikr',

    // ---------- AMBIGUOUS / PROFILE-SENSITIVE REGIONAL FORMS ----------
    'ṛaka',
    'ṛhaṇa',
    'ṟāma',
    'ẏogin',
    'žaṇa',
    'xaiva',
    'k͟hāna',
    'ġaurī',
    'ǧñāna',
    'ḻakṣmī',

    // ---------- VEDIC / CHANTING MARK TOLERANCE IN LATIN INPUT ----------
    'agním',
    'agnìm',
    'sómā',
    'prāṇá',
    'ṛ̀ta',
    'ṛ́ṣi',
    'ā́tman',
    'ū̀rjā',
    'ḷ́kāra',
    'm̐tra',

    // ---------- NOISY LATIN / LOANWORD DIACRITIC INPUT ----------
    'façade-mantra',
    'piñata-yajña',
    'São-saṃskāra',
    'naïve-vedānta',
    'œuvre-yoga',
    'smørrebrød-śāstra',
    'Łódź-kṣetra',
    'straße-dharma',
    'Þora-tantra',
    'ðarma-śāstra',

    // ---------- MIXED PUNCTUATION / WORD-BOUNDARY STRESS TESTS ----------
    'śrī-kṛṣṇa',
    'śrī/kṛṣṇa',
    'śrī.kṛṣṇa',
    'śrī,kṛṣṇa',
    'śrī:kṛṣṇa',
    'śrī;kṛṣṇa',
    '(kṛṣṇa)',
    '[śiva]',
    '{rāma}',
    '"gītā"',
    "'jñāna'",
    '...saṃsāra...',
    'kṛṣṇa—rāma',
    'śiva–śakti',
    'oṁ/śāntiḥ/śāntiḥ',
    "te'pi, sa'pi, tathā'pi",

    // ---------- CASE / TITLECASE / ALLCAPS STRESS TESTS ----------
    'KṚṢṆA',
    'ŚRĪMADBHAGAVADGĪTĀ',
    'JÑĀNAYOGA',
    'KĔŚAVA',
    'KǦAṆA',
    'KƊA',
    'KƁA',
    'OṂ NAMAḤ ŚIVĀYA',

    // ---------- DENSE COMPOUNDS / LONGER SCHOLARLY FORMS ----------
    'sarvajñātmabhāva',
    'paramārthasatya',
    'śabdānuśāsana',
    'adhyavasāya',
    'anirvacanīyatā',
    'prajñāpāramitā',
    'mahāvākyārtha',
    'sarvasaṃskārānityatā',
    'duḥkhānupaśyanā',
    'caitanyamātra',
    'svātantryaśakti',
    'śāstrārthavicāra',
    'brahmavidyārṇava',
  ];

  print('--- Default (smart final-a, gy for jñ) ---');
  for (final s in samples) {
    print('$s -> ${s.toPlainEnglishFromIast()}');
  }

  print('\n--- Keep all final "a" (scholarly) ---');
  const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);
  for (final s in ['Rāma', 'vrata', 'Kṛṣṇa', 'Lakṣmaṇa']) {
    print('$s -> ${s.toPlainEnglishFromIast(options: keepA)}');
  }

  print('\n--- Always drop final "a" (Hindi-style) ---');
  const dropA = IastPlainEnglishOptions(finalA: FinalAPolicy.drop);
  for (final s in ['Rāma', 'vrata', 'Kṛṣṇa', 'Lakṣmaṇa']) {
    print('$s -> ${s.toPlainEnglishFromIast(options: dropA)}');
  }

  print('\n--- jñ as "jna" instead of "gy" ---');
  const jna = IastPlainEnglishOptions(jna: JnaPolicy.jna);
  for (final s in ['jñāna', 'yajña']) {
    print('$s -> ${s.toPlainEnglishFromIast(options: jna)}');
  }

  print('\n--- Extended Indic profile ---');
  const extended = IastPlainEnglishOptions(
    profile: RomanizationProfile.extendedIndic,
  );
  for (final s in ['xaṇḍa', 'xaiva', 'qaum', 'ʔāgama']) {
    print('$s -> ${s.toPlainEnglishFromIast(options: extended)}');
  }

  print('\n--- Extended Indic with apostrophe glottal stop ---');
  const extendedApostrophe = IastPlainEnglishOptions(
    finalA: FinalAPolicy.keep,
    profile: RomanizationProfile.extendedIndic,
    glottalStop: GlottalStopPolicy.apostrophe,
  );
  for (final s in ['ʔāgama', 'kʔa']) {
    print('$s -> ${s.toPlainEnglishFromIast(options: extendedApostrophe)}');
  }
}
