/// Plain classical-source wording for text that comes from the rules data.
///
/// The bundled rules carry working notes next to the verse references:
/// scan and line numbers, edition-checking tags, review ids. None of that
/// belongs on screen. [plainSource] keeps the reference a reader can use
/// (text, chapter, verse, edition) and drops the rest.
library;

/// Words that must never reach the screen, for tests and the data check.
final RegExp internalWording = RegExp(
  r'rule archit[e]ct|archit[e]ct\b|omni[a-z]*|sub-?agen[t]|executo[r]|provenanc[e]|'
  r'ledge[r]|\bpas[s] ?\d+[a-z]?\b|pas[s][8]|\b[78]D?-FINA[L]|8-COR[E]|\bOCR\b|'
  r'djvu|local copy|\bwitness(es)?\b|text line|PDF p\d|\(W\)|spec_model|'
  r'read from scan|\bscan batch|garbled|frozen|archive\.org',
  caseSensitive: false,
);

/// Upper-case abbreviations that would also match ordinary words when the
/// check ignores case.
final RegExp internalAbbreviations = RegExp(
  r'\bAI\b|\bDSL\b|\bLLM\b|\bJ-\d+|\bP\d-C\d+|\bP[8][-\w]*|'
  r'\b[A-Z0-9_]*-P\d-?\d+|\bUNVERIFIED\b|NOT_STATED|\bDEF-[A-Z0-9_-]+|'
  r'\b[A-Z][A-Z0-9]*(?:_[A-Z][A-Z0-9]*)+\b|\b[A-Z]+(?:_[A-Z]+)*-\d{3}[a-z]?\b',
);

/// Whether [s] holds wording that must not be shown.
bool hasInternalWording(String s) =>
    internalWording.hasMatch(s) || internalAbbreviations.hasMatch(s);

typedef _Step = (RegExp, String Function(Match));

String _drop(Match _) => '';

final List<_Step> _steps = [
  // Review tags in square brackets and bracketed rule references.
  (RegExp(r'\s*\[P\d+-C\d+\]'), _drop),
  // Bracketed working notes that carry a numbered decision id.
  (RegExp(r'\s*\([^()]*\bJ-\d+\b[^()]*\)'), _drop),
  (RegExp(r',?\s*\bJ-\d+\b'), _drop),
  // Edition-checking tag.
  (RegExp(r'\s*\(W\)'), _drop),
  // Scan details inside an edition bracket: "(NSP, DLI OCR)" -> "(NSP)".
  (
    RegExp(r',\s*(?:(?:archive\.org|DLI|djvu)\s+)*OCR(?=\))',
        caseSensitive: false),
    _drop
  ),
  (RegExp(r'\s*\((?:djvu\s+)?OCR[^()]*\)', caseSensitive: false), _drop),
  (RegExp(r'\s*\([^()]*\bOCR\b[^()]*\)', caseSensitive: false), _drop),
  (RegExp(r',?\s*\bOCR line \d+', caseSensitive: false), _drop),
  (RegExp(r'\s*\((?:local copy|frozen)[^()]*\)', caseSensitive: false), _drop),
  (RegExp(r',\s*frozen[^()]*(?=\))', caseSensitive: false), _drop),
  (RegExp(r'\s*\(text line \d+\)', caseSensitive: false), _drop),
  (RegExp(r'\s*[/;,]\s*PDF p\d+(?:[–-]\d+)?', caseSensitive: false), _drop),
  (RegExp(r'\s*\(PDF[^()]*\)', caseSensitive: false), _drop),
  (RegExp(r';\s*(?:imprint|year)/[^;)]*', caseSensitive: false), _drop),
  (RegExp(r';\s*printed\s*\d+/PDF\s*\d+[^;)]*', caseSensitive: false), _drop),
  // Which scan or pass a note came from, and rule ids named in a note.
  (
    RegExp(
        r'\s*\([^()]*\b(?:pas[s] ?\d+|scan batch|garbled|transcribed|'
        r'[A-Z_]+-P\d+-\d+|[A-Z_]+-P\d+-\d+/\d+|[A-Z]+_NOT_STATED|'
        r'conflict P\d-C\d+|P\d-C\d+|P[8]V-[A-Z0-9-]+|SUPV-[A-Z0-9-]+|UNVERIFIED)\b[^()]*\)',
        caseSensitive: false),
    _drop
  ),
  (RegExp(r'\s*\blist read from scan\b', caseSensitive: false), _drop),
  (RegExp(r'\s*Completes pas[s] ?\d+[^.;]*\.?', caseSensitive: false), _drop),
  (RegExp(r'\s*\(?\bP\d-C\d+\)?', caseSensitive: false), _drop),
  (RegExp(r'\bpas[s] ?\d+\b', caseSensitive: false), _same('earlier reading')),
  // Source-checking vocabulary.
  (RegExp(r'\bUNVERIFIED\b'), _same('uncertain')),
  (RegExp(r'\b8-COR[E]\b'), _same('core')),
  (RegExp(r'\s*\((?:W|[^()]*\bW\b[^()]*;[^()]*)\)'), _drop),
  (RegExp(r'\s*\([^()]*,\s*P\d+-\d+[^()]*\)', caseSensitive: false), _drop),
  (RegExp(r'\s*\b[A-Z_]+-P\d+-\d+(?:/\d+)?\b'), _drop),
  (RegExp(r'\b[A-Z]+_NOT_STATED\b'), _same('not stated by the text')),
  (RegExp(r'\bNOT_STATED\b'), _same('not stated by the text')),
  // Verse references written with an underscore: "YajñS_1.12" -> "YajñS 1.12".
  (RegExp(r'([A-Za-zñŚśṃ]+)_(\d)'), (m) => '${m.group(1)} ${m.group(2)}'),
  // Rule ids named in a note.
  (RegExp(r'\s*\b[A-Z]+(?:_[A-Z]+)*-\d{3}[a-z]?\b'), _drop),
  // Internal codes and scan wording left in notes.
  (
    RegExp(r'\b[A-Z0-9]+(?:_[A-Z0-9]+)*_NOT_STATED(?::[A-Z0-9_-]+)*:\s*'),
    _drop
  ),
  (
    RegExp(r'\b[A-Z0-9]+(?:_[A-Z0-9]+)*_NOT_STATED\b'),
    _same('not stated by the text')
  ),
  (RegExp(r'\bDEF-[A-Z0-9_-]+'), _same('the definition')),
  (
    RegExp(r',?\s*(?:archive\.org\s+)?(?:djvu\s+)?OCR\b(?!\s+noise)',
        caseSensitive: false),
    _drop
  ),
  (RegExp('OCR noise', caseSensitive: false), _same('a misprint')),
  (RegExp(r'\bDjVu\b'), _same('printed')),
  (RegExp(r'\s*—\s*PASS\w+[^—]*$'), _drop),
  (RegExp(r'^pas[s] ?\d+[a-z]? check [^:]*:\s*', caseSensitive: false), _drop),
  (RegExp(r'\s*\((?:same-work|stated)[^()]*P\d+-\d+[^()]*\)'), _drop),
  (RegExp(r'\s*\(option [A-Z_]+ switches it off\)'), _drop),
  (RegExp(r'\b[A-Z][A-Z0-9]*(?:_[A-Z][A-Z0-9]*)+(?::\s*[A-Z]+\b)?'), _drop),
  (RegExp(r'\s*\(archive\.org[^()]*\)', caseSensitive: false), _drop),
  (RegExp(r'\s*\([^()]*\bPASS\w+[^()]*\)'), _drop),
  (RegExp(r',?\s*PASS\w+\s+(?:page\s+)?transcription lines [\d-]+'), _drop),
  (RegExp(r',\s*lines \d+-\d+'), _drop),
  (RegExp(r'\be-text line\b', caseSensitive: false), _same('printed text')),
  // Reviewer wording.
  (
    RegExp('without rule archit[e]ct review', caseSensitive: false),
    _same('without a further check')
  ),
  (RegExp('rule archit[e]ct', caseSensitive: false), _same('the reviewer')),
  // "witness" is a scan-checking term; the plain word is the text.
  (
    RegExp(r'\b(this|that|typed|mediated) witness(?:es)?\b',
        caseSensitive: false),
    (m) => '${m.group(1)} text'
  ),
  (RegExp(r'\bwitnesses\b', caseSensitive: false), _same('editions')),
  (RegExp(r'\bwitness\b', caseSensitive: false), _same('edition')),
  // Tidy-up.
  (RegExp(r'\(\s*\)'), _drop),
  (RegExp(r'\s+([,;.)])'), (m) => m.group(1)!),
  (RegExp(r'[,;]\s*$'), _drop),
  (RegExp(r'\s{2,}'), _same(' ')),
];

String Function(Match) _same(String to) => (_) => to;

/// [text] without working notes, scan or line numbers and review tags.
String plainSource(String? text) {
  if (text == null || text.isEmpty) {
    return '';
  }
  var s = text;
  for (final (pattern, to) in _steps) {
    s = s.replaceAllMapped(pattern, to);
  }
  return s.trim();
}
