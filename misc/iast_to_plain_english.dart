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
    'Kr̥ṣṇa', // decomposed input (r + combining ring below)

    // ---------- VISARGA & ANUSVĀRA EDGE CASES ----------
    'duḥkha', // visarga + consonant
    'antaḥkaraṇa', // visarga in compound
    'niḥśvāsa', // visarga + ś
    'duḥśāsana', // visarga + ś
    'saṃsāra', // anusvāra + s
    'saṃyoga', // anusvāra + y
    'saṃvāda', // anusvāra + v
    'siṃha', // anusvāra + h
    'saṃhitā', // anusvāra + h
    'aṃśa', // anusvāra + ś
    'saṃśaya', // anusvāra + ś
    'saṅkalpa', // ṅ instead of ṃ
    'sañcaya', // ñ + c
    'khaṇḍa', // ṇ + ḍ
    'daṇḍa', // ṇ + ḍ

    // ---------- COMPLEX CONJUNCTS ----------
    'sattva', // double t + v
    'tattva', // double t + v
    'mahattva', // h + double t + v
    'buddhi', // double d + h
    'śuddhi', // double d + h
    'mantra', // n + t + r
    'yantra', // n + t + r
    'kārtikeya', // r + t + k
    'mūrti', // r + t
    'kīrtana', // r + t + n
    'prakṛti', // k + r
    'vikrama', // k + r + m
    'cakra', // k + r
    'vajra', // j + r
    'agra', // g + r
    'nigraha', // g + r + h
    'pratiṣṭhā', // ṣ + ṭ + h
    'adhiṣṭhāna', // ṣ + ṭ + h + n
    'niṣṭhā', // ṣ + ṭ + h
    'utkṣepa', // t + kṣ
    'saṅkṣepa', // ṅ + kṣ
    'sākṣī', // k + ṣ
    'dīkṣā', // k + ṣ + ā
    'mokṣa', // k + ṣ
    'vṛkṣa', // k + ṣ
    'pakṣa', // k + ṣ
    'sūkṣma', // k + ṣ + m
    'tīkṣṇa', // k + ṣ + ṇ
    'dhyāna', // dh + y
    'adhyāya', // dh + y
    'madhya', // dh + y
    'vidyā', // d + y
    'uddyoga', // d + d + y
    'paryaṅka', // r + y + ṅ
    'ārya', // r + y
    'kārya', // r + y
    'vīrya', // r + y
    'sva', // s + v
    'svara', // s + v + r
    'svapna', // s + v + p + n
    'śvāsa', // ś + v
    'īśvara', // ś + v + r
    'aiśvarya', // ś + v + r + y
    'dhvaja', // dh + v + j
    'pakva', // k + v
    'vākya', // k + y
    'satya', // t + y
    'nitya', // t + y
    'mṛtyu', // t + y
    'bhrātṛ', // bh + r + t + ṛ (ṛ at end!)
    'pitṛ', // t + ṛ (ṛ at end!)
    'mātṛ', // t + ṛ
    'dātṛ', // t + ṛ
    'bhrātr̥', // decomposed ṛ
    'mitra', // t + r
    'citra', // t + r
    'putra', // t + r
    'rāṣṭra', // ṣ + ṭ + r
    'śāstra', // s + t + r (ligature)
    'astra', // s + t + r
    'yajñopavīta', // jñ in compound
    'vijñāna', // jñ
    'ājñā', // jñ + ā
    'prājña', // jñ
    'yajñeśvara', // jñ + e
    'jñātṛ', // jñ + ṛ at end

    // ---------- ASPIRATED CONSONANT CLUSTERS ----------
    'agni', // g + n
    'vighna', // gh + n
    'cihna', // h + n
    'brāhmaṇa', // h + m (in brāhma)
    'brahman', // n at end (rare)
    'vahni', // h + n
    'jihvā', // h + v
    'gṛhṇa', // h + ṇ
    'uṣṇa', // ṣ + ṇ
    'kṛṣṇa', // ṣ + ṇ (smaller case)
    'viṣṇu', // ṣ + ṇ
    'vaiṣṇava', // ṣ + ṇ + v
    'kārtsnya', // complex: r+t+s+n+y
    'autsukya', // t+s+k+y
    'mātsarya', // t+s+r+y

    // ---------- SPECIAL VOWEL COMBINATIONS ----------
    'gau', // diphthong ending
    'nau', // diphthong ending
    'vai', // diphthong
    'kau', // diphthong
    'aiśvarya', // ai + śv
    'aupaniṣada', // au + p
    'aihikā', // ai + h
    'audārya', // au + d
    'ṛṇam', // ṛ + ṇ (very tricky start)
    'ṝṇa', // ṝ + ṇ
    'ḷkāra', // ḷ start
    'ḹkāra', // ḹ start
    'ṛtam', // ṛ + t
    'ṛddhi', // ṛ + dd
    'ṛṣabha', // ṛ + ṣ
    'kḷpta', // ḷ + p + t
    'dṛṣṭi', // ṛ + ṣ + ṭ
    'sṛṣṭi', // ṛ + ṣ + ṭ
    'vṛddha', // ṛ + dd

    // ---------- CHANDRABINDU ----------
    'cā̐da', // chandrabindu (if supported)
    'mā̐', // chandrabindu at end

    // ---------- AVAGRAHA (ऽ) ----------
    "te'pi", // avagraha represented as '
    "sa'pi", // avagraha
    "sā'dhvī", // avagraha within
    "tathā'pi", // avagraha
    "cā'haṁ", // avagraha before visarga

    // ---------- COMPOUNDS & PHRASES ----------
    'ŚrīmadBhagavadGītā', // no spaces
    'saccidānanda', // sat+cit+ānanda
    'sadānanda', // sadā+ānanda
    'paramānanda', // parama+ānanda
    'brahmānanda', // brahma+ānanda
    'RādhāKṛṣṇa', // no space
    'ŚivaLiṅga', // compound
    'nārāyaṇa', // long ā + y + ṇ
    'nārāyaṇīya', // even longer
    'mahābhārata', // well-known
    'rāmāyaṇa', // rāmā+ayaṇa
    'vālmīki', // long ā + l
    'vyāsa', // long ā
    'pārvatī', // long ī
    'gaṇapati', // ṇ + p
    'gaṇeśa', // ṇ + e
    'durgā', // long ā end
    'kālī', // long ī end
    'sarasvatī', // long ī end
    'lakṣmī', // long ī end
    'pārvatīpati', // compound
    'umāmaheśvara', // compound
    'nandikeśvara', // compound
    'viśvanātha', // compound
    'jagannātha', // compound
    'raghunātha', // compound
    'sītārāma', // compound
    'rādhāramaṇa', // compound
    'govinda', // v + nd
    'gopāla', // long ā
    'mādhava', // long ā end
    'keśava', // e + ś
    'vāsudeva', // long ā + s
    'sarvottama', // rv + tt
    'nirguṇa', // r + g
    'saguṇa', // g + ṇ
    'nirākāra', // long vowels
    'sākāra', // long vowels
    'nirvikalpa', // r + v + k
    'savikalpa', // v + k
    'aham', // ends with m
    'aham̐', // ends with m̐
    'brahma', // ends with a
    'brahmā', // ends with ā
    'brahmaṇe', // instrumental
    'brahmaṇaḥ', // ablative/genitive
    'ātma', // ā + m
    'ātmanaḥ', // long
    'paramātma', // compound
    'paramātmā', // compound + long
    'jīvātma', // compound
    'jīvātmā', // compound + long

    // ---------- NUMBERS/SPECIAL ----------
    'Om̐', // Om with chandrabindu
    'Oṁ', // Om with dot above
    'oṁ', // Om with ṁ
    'śrīḥ', // ends with ḥ after ī
    'guruḥ', // ends with ḥ
    'bhagavān', // n end
    'mahān', // n end
    'rājan', // n end
    'ātman', // n end

    // ---------- VERY LONG WORDS ----------
    'antaryāmitva', // internal + compound
    'vyavahārika', // vyava+hārika
    'pāramārthika', // pāramā+ārthika
    'ādhidaivika', // ādhi+daivika
    'ādhibhautika', // ādhi+bhautika
    'ādhyātmika', // ādhi+ātmika
    'prātibhāsika', // prātibhā+sika
    'vaiśeṣika', // vai+śeṣika
    'sāṅkhyayoga', // sāṅkhya+yoga
    'aṣṭāṅgayoga', // aṣṭa+aṅga+yoga
    'haṭhayoga', // haṭha+yoga
    'rājayoga', // rāja+yoga
    'karmayoga', // karma+yoga
    'bhaktiyoga', // bhakti+yoga
    'jñānayoga', // jñāna+yoga
    'dhyānayoga', // dhyāna+yoga
    'prāṇāyāma', // prāṇa+āyāma
    'pratyāhāra', // prati+āhāra
    'dhāraṇā', // dhāraṇā
    'samādhi', // samādhi (short i at end)
    'samādhī', // long ī at end

    // ---------- DECLINED FORMS ----------
    'putrāya', // dative
    'putrasya', // genitive
    'putreṇa', // instrumental
    'putrebhyaḥ', // dative plural
    'putrāṇām', // genitive plural
    'putreṣu', // locative plural
    'nadyām', // locative
    'nadyāḥ', // ablative/genitive
    'gurave', // dative
    'guroḥ', // genitive
    'munayaḥ', // plural nominative
    'munīnām', // genitive plural
    'munibhiḥ', // instrumental plural
    'phalam', // fruit (nom)
    'phalāni', // plural
    'phaleṣu', // locative plural

    // ---------- DECOMPOSED UNICODE (NFD) ----------
    'Kr̥ṣṇa', // decomposed
    'Śiva', // decomposed Ś
    'Rāma', // decomposed ā
    'śānti', // fully decomposed
    'kr̥ṣṇa', // lowercase decomposed

    // ---------- MIXED CONTENT ----------
    'Kṛṣṇa said "namaste" to Arjuna', // mixed English
    '123 Kṛṣṇa 456', // numbers
    'Kṛṣṇa\nRāma', // newline
    '  Śiva   ', // leading/trailing spaces
    '', // empty
    'a', // single char
    'ā', // single long vowel

    // ---------- ULTIMATE EDGE CASES ----------
    'kṛtsna', // all complete
    'tryambaka', // tr + y
    'sāṁkhya', // alternate anusvāra
    'sāṃkhya', // another anusvāra
    'Upaniṣad', // capital + mixed
    'upaniṣat', // ends in t
    'jagat', // ends in t
    'mahān', // ends in n
    'brahman', // ends in n (neuter stem)
    'vāri', // ends in short i
    'madhu', // neuter plural
    'manāṁsi', // neuter plural with an anusvāra
    'havīṁṣi', // neuter plural
    'ekādaśa', // number 11
    'dvādaśa', // 12
    'trayodaśa', // 13
    'caturdaśa', // 14
    'pañcadaśa', // 15
    'ṣoḍaśa', // 16 (special form)
    'saptadaśa', // 17
    'aṣṭādaśa', // 18
    'ūnaviṃśati', // 19
    'viṃśati', // 20
    'triṃśat', // 30
    'catvāriṃśat', // 40
    'pañcāśat', // 50
    'ṣaṣṭi', // 60
    'saptati', // 70
    'aśīti', // 80
    'navati', // 90
    'śatam', // 100
    'sahasram', // 1000
    'ayutam', // 10000
    'niyutam', // 100000
    'prayutam', // million
    'koṭi', // crore

    // ---------- COMMON MANTRA ENDINGS ----------
    'namaḥ', // very common
    'svāhā', // offerings
    'vaṣaṭ', // ritual
    'svadhā', // ancestors
    'oṁ namaḥ śivāya', // famous mantra
    'oṁ namo nārāyaṇāya', // another famous
    'hariḥ oṁ', // common closing
    'śāntiḥ śāntiḥ śāntiḥ', // peace chant

    // ---------- ADDITIONAL SANSKRIT / HINDI-BORROWED FORMS ----------
    'śraddhā', // common Sanskrit/Hindi borrowing
    'kriyā', // productive -yā form
    'upādhyāya', // complex -yāya ending
    'anugraha', // -graha should keep final a
    'saṃjñā', // jñ + long final ā
    'vidyālaya', // productive -laya ending
    'bhāratīya', // productive -īya ending
    'rājya', // j + y cluster
    'kāvya', // v + y cluster
    'śikṣā', // kṣ + ā
    'śikṣaka', // kṣ + k
    'saṃskṛti', // common learned form
    'bhakti', // common borrowing
    'śakti', // common borrowing
    'mahimā', // long final ā
    'udyoga', // dy + g
    'tyāga', // ty + g
    'upayoga', // y + g

    // ---------- EXTENDED INDIC / ISO-STYLE VOWEL FORMS ----------
    'ĕka', // regional short e/a-like vowel
    'ăgama', // combining breve
    'êka', // candra e style
    'ĕkānta', // decomposed short e
    'ŏjas', // short o style
    'ŏmka', // decomposed short o
    'kævalya', // candra a / Marathi-style
    'koeśa', // oe sequence
    'kōeśvara', // ōe sequence
    'kooeśa', // ooe sequence
    'kawśika', // aw sequence
    'kueśa', // ue sequence
    'kūeśa', // ūe sequence
    'kuueśa', // uue sequence
    'ê̄śa', // long candra e style
    'ā̂tman', // stacked mark noise on long vowel
    'a̍gni', // Vedic-like accent mark
    'a̎nna', // double acute noise
    'a̱tman', // macron below / line below noise
    'a̲nanta', // underline variant

    // ---------- EXTENDED INDIC / ISO-STYLE CONSONANT FORMS ----------
    'ṉāda', // regional dental n
    'ṟāja', // regional r
    'ḻīlā', // regional l
    'ġaṇa', // dotted g
    'ǧana', // caron g / alternate regional g
    'žaṭa', // caron z / regional zh
    'ẏajña', // dotted y / regional ya
    'ʔāgama', // glottal stop
    'ɗaṇḍa', // implosive d style
    'ɓakti', // implosive b style
    'k͟haṇḍa', // tied kh
    'xaṇḍa', // Persian/Urdu loan kh style
    'ḫāna', // h-with-line style kh fallback
    'ƞaṭa', // alternate engma-like n
    'ŋaṇa', // engma
    'ħaṭha', // barred h
    'ẖara', // h with line below style
    'ḏharma', // d with line below
    'ṯīkā', // t with line below
    'ḳarma', // k with dot below
    'ẓamāna', // z with dot below
    'ṡakti', // s with dot above
    'ṙṣi', // r with dot above
    'ḍḍa', // explicit retroflex doubled stop spelling
    'yyaśa', // heavy ya style
    'ggaṇa', // explicit regional doubled g spelling
    'jjaṭa', // explicit regional doubled j spelling

    // ---------- DECOMPOSED / REORDERED COMBINING-MARK EDGE CASES ----------
    'ṝṣi', // decomposed ṝ-like sequence in word
    'ṝṣi', // reordered combining marks
    'ḹka', // decomposed ḹ-like sequence
    'ḹka', // reordered ḹ-like sequence
    'ṣ́akti', // ṣ with extra acute noise
    'śaṅkara', // decomposed ś
    'ñāna', // decomposed ñ-like sequence
    'ṁaṅgala', // dot above on m
    'ṃ̄', // stacked m marks
    'ā̐nanda', // macron + chandrabindu
    'a̐̄nanda', // chandrabindu + macron
    'ōṃkāra', // decomposed ō + anusvara style noise
    'ḥṛdaya', // decomposed h-dot-below + vocalic r
    'ḵṣetra', // underlined k noise before ṣ
    'g̱aṇeśa', // line-below g variant
    'żikr', // dotted z in mixed text

    // ---------- AMBIGUOUS / PROFILE-SENSITIVE REGIONAL FORMS ----------
    'ṛaka', // ambiguous under profile
    'ṛhaṇa', // ambiguous under profile
    'ṟāma', // regional r vs Sanskrit r
    'ẏogin', // dotted y form
    'žaṇa', // zh-style regional consonant
    'xaiva', // kha/xa convention
    'k͟hāna', // tied kh convention
    'ġaurī', // dotted g convention
    'ǧñāna', // mixed extended + jñ-ish onset
    'ḻakṣmī', // regional l with core IAST cluster

    // ---------- VEDIC / CHANTING MARK TOLERANCE IN LATIN INPUT ----------
    'agním', // acute accent noise
    'agnìm', // grave accent noise
    'sómā', // accented long-vowel word
    'prāṇá', // final acute
    'ṛ̀ta', // grave on vocalic r
    'ṛ́ṣi', // acute on vocalic r
    'ā́tman', // acute on long a
    'ū̀rjā', // grave on long u
    'ḷ́kāra', // acute on vocalic l
    'm̐tra', // standalone chandrabindu-style combining mark on m

    // ---------- NOISY LATIN / LOANWORD DIACRITIC INPUT ----------
    'façade-mantra', // cedilla in mixed token
    'piñata-yajña', // tilde n in mixed token
    'São-saṃskāra', // tilde vowel in mixed token
    'naïve-vedānta', // diaeresis in mixed token
    'œuvre-yoga', // ligature oe
    'smørrebrød-śāstra', // stroked o
    'Łódź-kṣetra', // stroked l + acute z
    'straße-dharma', // eszett
    'Þora-tantra', // thorn
    'ðarma-śāstra', // eth

    // ---------- MIXED PUNCTUATION / WORD-BOUNDARY STRESS TESTS ----------
    'śrī-kṛṣṇa', // hyphenated
    'śrī/kṛṣṇa', // slash-separated
    'śrī.kṛṣṇa', // period-separated
    'śrī,kṛṣṇa', // comma-separated
    'śrī:kṛṣṇa', // colon-separated
    'śrī;kṛṣṇa', // semicolon-separated
    '(kṛṣṇa)', // parentheses
    '[śiva]', // brackets
    '{rāma}', // braces
    '"gītā"', // quoted token
    '\'jñāna\'', // single-quoted token
    '...saṃsāra...', // ellipsis around word
    'kṛṣṇa—rāma', // em dash separator
    'śiva–śakti', // en dash separator
    'oṁ/śāntiḥ/śāntiḥ', // slash-delimited mantra
    'te\'pi, sa\'pi, tathā\'pi', // multiple avagraha-like apostrophes

    // ---------- CASE / TITLECASE / ALLCAPS STRESS TESTS ----------
    'KṚṢṆA', // all caps core IAST
    'ŚRĪMADBHAGAVADGĪTĀ', // all caps compound
    'JÑĀNAYOGA', // all caps jñ
    'KĔŚAVA', // extended uppercase vowel
    'KǦAṆA', // extended uppercase consonant
    'KƊA', // uppercase implosive
    'KƁA', // uppercase implosive b
    'OṂ NAMAḤ ŚIVĀYA', // mantra in caps

    // ---------- DENSE COMPOUNDS / LONGER SCHOLARLY FORMS ----------
    'sarvajñātmabhāva', // jñ + tm + bh
    'paramārthasatya', // learned compound
    'śabdānuśāsana', // ś + bd + nu + śā
    'adhyavasāya', // dhy + vas + āya
    'anirvacanīyatā', // long philosophical form
    'prajñāpāramitā', // jñā + pāra + mitā
    'mahāvākyārtha', // vākya + artha
    'sarvasaṃskārānityatā', // long saṃskāra compound
    'duḥkhānupaśyanā', // visarga + kh + long vowels
    'caitanyamātra', // ai + nya + mātra
    'svātantryaśakti', // svā + tr + ya + śakti
    'śāstrārthavicāra', // śāstra + artha + vicāra
    'brahmavidyārṇava', // dense learned compound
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
