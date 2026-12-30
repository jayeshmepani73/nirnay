import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../astrology/panchanga/muhurta/activity_rules/activity_rules.dart'
    show loadSpecAssets;
import '../../../src/services/engine_worker.dart';
import '../../../src/services/view_cache_store.dart';
import 'activity_rules_worker.dart';
import 'unified_worker.dart';
import '../kundli_controller.dart' show KundliProfile;

/// State of the Activities tab: the verdict of every activity at one
/// instant and place, the user's entries per activity and rule options.
///
/// Computation runs on the engine isolate. Results are memoized per
/// instant, place, month setting, entries and options; in "now" mode the
/// day's result is kept on disk, so it is recomputed only when the date,
/// the place or a setting changes (or on an explicit refresh).
class MuhurtaActivitiesController extends ChangeNotifier {
  MuhurtaActivitiesController({
    required this.kernelPath,
    ViewCacheStore? store,
    Future<SharedPreferences> Function()? prefs,
    DateTime Function()? clock,
    Future<String> Function()? unifiedAsset,
  })  : _store = store ?? viewCacheStore,
        _unifiedAsset = unifiedAsset ??
            (() => rootBundle.loadString(unifiedAssetPath, cache: false)),
        _prefs = prefs ?? SharedPreferences.getInstance,
        _clock = clock ?? DateTime.now;

  final String? kernelPath;
  final ViewCacheStore _store;
  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() _clock;
  final Future<String> Function() _unifiedAsset;

  /// The supplement unified classifier (RULES-1.0.0: UC-1.0.0 + core-29 +
  /// the extended list). The base rules file `muhurta_activity_rules_base.json` stays bundled
  /// beside it for reference.
  static const unifiedAssetPath =
      'assets/muhurta_unified/muhurta_activity_rules.json';

  static const bucketsAssetPath =
      'assets/muhurta_unified/panditji_field_buckets.json';

  /// The UC-1.0.0 classifier alone (kept for reference and tests).
  static const unifiedAssetPathUc =
      'assets/muhurta_unified/unified_classifier.json';
  static const unifiedNamespace = 'muhurta_unified_v3';
  static const _detailsKey = 'muhurta_your_details_v1';
  // v2: the extended list is on by default since RULES (note 62); the v1
  // value was saved while it defaulted to off, so it is not carried over.
  static const _extendedKey = 'muhurta_extended_texts_v2';
  // v2: RULES variant groups.
  static const _variantsKey = 'muhurta_variant_choice_v2';
  static const _peopleKey = 'muhurta_people_v1';
  static const _lastPickedKey = 'muhurta_last_picked_v1';
  static const _lifeFactsKey = 'muhurta_life_facts_v1';
  static const _almanacKey = 'muhurta_almanac_checks_v1';

  /// Days scanned for windows: a quick first pass, then the full range.
  static const quickDays = 7;
  static const fullDays = 31;

  static const cacheNamespace = 'muhurta_activities_v1';
  static const _inputsKey = 'muhurta_activity_inputs_v1';
  static const _optionsKey = 'muhurta_activity_options_v1';

  double latitude = 0;
  double longitude = 0;
  String timezone = 'UTC';

  /// The app's month setting (`amanta` / `purnimanta`); null until set.
  String? masaSystem;

  /// The chosen moment; null means now.
  DateTime? moment;

  /// Result of [evaluateDay] for the current instant.
  Map<String, Object?>? day;

  /// Result of [scanUnified] from the shown instant's local date: the
  /// unified verdict now and the exact windows of every activity.
  Map<String, Object?>? unified;

  /// True while a longer scan than [unified] covers is running.
  bool unifiedBusy = false;
  String? unifiedError;

  /// Spec-derived labels and inputs ([ruleCatalog]).
  Map<String, Object?>? catalog;

  bool busy = false;
  String? error;

  /// Entries the user made, per activity (field -> value).
  Map<String, Map<String, Object?>> inputs = {};

  /// "Your details": optional caller facts shared by every activity (field
  /// id -> value; dates as `YYYY-MM-DD`). A fact left out keeps a window
  /// "doable if your details fit".
  Map<String, Object?> details = {};

  /// Read the extended-list texts too (on by default since RULES).
  bool includeExtended = true;

  /// The reading followed where the texts differ (group -> option).
  Map<String, String> variants = {};

  /// Whose-event? charts, per activity and slot (bride, groom, doer, …).
  Map<String, Map<String, Map<String, Object?>>> people = {};

  /// Plain life-fact answers, per activity (tradition, death, direction, …).
  Map<String, Map<String, Object?>> lifeFacts = {};

  /// Popular almanac checks (choghadiya, rahu kaal, …); on by default.
  bool almanacChecks = true;

  /// Saved kundli profiles the Whose-event? picker offers.
  List<KundliProfile> savedProfiles = [];

  /// Opens the saved-kundli form and returns the profile that was saved
  /// (null when cancelled). Set by the app; tests leave it unset.
  Future<KundliProfile?> Function(BuildContext context)? addProfile;

  /// Profile id last picked for each slot (bride, groom, doer, ...), used to
  /// list that person first the next time.
  Map<String, String> lastPicked = {};

  /// Saved profiles in picker order: the last pick for [slot] first.
  List<KundliProfile> profilesFor(String slot) {
    final last = lastPicked[slot];
    return [
      ...savedProfiles.where((p) => p.id == last),
      ...savedProfiles.where((p) => p.id != last),
    ];
  }

  /// Replaces the saved list. A person already picked from a profile that
  /// was edited keeps in step with the saved birth details.
  Future<void> syncProfiles(List<KundliProfile> profiles) async {
    savedProfiles = List.of(profiles);
    var changed = false;
    final next = <String, Map<String, Map<String, Object?>>>{};
    for (final e in people.entries) {
      final slots = <String, Map<String, Object?>>{};
      for (final s in e.value.entries) {
        final id = s.value['id'];
        final p =
            id == null ? null : profiles.where((x) => x.id == id).firstOrNull;
        if (p == null) {
          slots[s.key] = s.value;
          continue;
        }
        final fresh = personFromProfile(p);
        if (jsonEncode(fresh) != jsonEncode(s.value)) {
          changed = true;
        }
        slots[s.key] = fresh;
      }
      next[e.key] = slots;
    }
    if (changed) {
      people = next;
      await _savePrefs();
      await refresh();
    }
    notifyListeners();
  }

  /// The birth map the engines read for a saved profile.
  static Map<String, Object?> personFromProfile(KundliProfile p) => {
        ...p.engineBirth,
        'name': p.name,
        'id': p.id,
        if (p.gender.isNotEmpty) 'gender': p.gender,
      };

  RuleOptions options = const RuleOptions();

  bool _loadedPrefs = false;
  SpecBundle? _spec;
  bool _workerHasSpec = false;
  final LinkedHashMap<String, Map<String, Object?>> _memo = LinkedHashMap();
  Timer? _debounce;
  int _generation = 0;

  /// The instant a "now" evaluation used (kept for the day).
  DateTime? _nowInstant;

  /// Sets place and month system; recomputes when either changed.
  void configure({
    required double latitude,
    required double longitude,
    required String timezone,
    required String masaSystem,
  }) {
    if (latitude == this.latitude &&
        longitude == this.longitude &&
        timezone == this.timezone &&
        masaSystem == this.masaSystem) {
      return;
    }
    this.latitude = latitude;
    this.longitude = longitude;
    this.timezone = timezone;
    this.masaSystem = masaSystem;
    _nowInstant = null;
    _schedule();
  }

  /// Sets the moment (null = now); recomputes when its minute changed.
  void setMoment(DateTime? t) {
    final a = t == null ? null : _minute(t);
    if (a == moment) {
      return;
    }
    moment = a;
    _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), refresh);
  }

  static DateTime _minute(DateTime t) => DateTime.fromMillisecondsSinceEpoch(
      t.millisecondsSinceEpoch ~/ 60000 * 60000);

  static String _iso(DateTime t) =>
      '${t.toUtc().toIso8601String().split('.').first}Z';

  String _localDate(DateTime t) {
    String two(int v) => '$v'.padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)}';
  }

  String get _settingsKey => jsonEncode(
      [latitude, longitude, timezone, masaSystem, inputs, options.toJson()]);

  String _digest(String s) => sha256.convert(utf8.encode(s)).toString();

  Future<void> _loadPrefs() async {
    if (_loadedPrefs) {
      return;
    }
    _loadedPrefs = true;
    try {
      final p = await _prefs();
      final i = p.getString(_inputsKey);
      if (i != null) {
        inputs = {
          for (final e in (jsonDecode(i) as Map).entries)
            '${e.key}': Map<String, Object?>.from(e.value as Map),
        };
      }
      final dt = p.getString(_detailsKey);
      if (dt != null) {
        details = Map<String, Object?>.from(jsonDecode(dt) as Map);
      }
      includeExtended = p.getBool(_extendedKey) ?? true;
      final vs = p.getString(_variantsKey);
      if (vs != null) {
        variants = Map<String, String>.from(jsonDecode(vs) as Map);
      }
      final pe = p.getString(_peopleKey);
      if (pe != null) {
        people = {
          for (final e in (jsonDecode(pe) as Map).entries)
            '${e.key}': {
              for (final s in (e.value as Map).entries)
                '${s.key}': Map<String, Object?>.from(s.value as Map),
            },
        };
      }
      recentActivities = p.getStringList(_recentKey) ?? recentActivities;
      final lp = p.getString(_lastPickedKey);
      if (lp != null) {
        lastPicked = Map<String, String>.from(jsonDecode(lp) as Map);
      }
      final lf = p.getString(_lifeFactsKey);
      if (lf != null) {
        lifeFacts = {
          for (final e in (jsonDecode(lf) as Map).entries)
            '${e.key}': Map<String, Object?>.from(e.value as Map),
        };
      }
      almanacChecks = p.getBool(_almanacKey) ?? true;
      final o = p.getString(_optionsKey);
      if (o != null) {
        options = RuleOptions.fromJson(
            Map<String, Object?>.from(jsonDecode(o) as Map));
      }
    } on Object catch (e) {
      debugPrint('Muhurta activity preferences not read: $e');
    }
  }

  Future<void> _savePrefs() async {
    try {
      final p = await _prefs();
      await p.setString(_inputsKey, jsonEncode(inputs));
      await p.setString(_optionsKey, jsonEncode(options.toJson()));
      await p.setString(_detailsKey, jsonEncode(details));
      await p.setBool(_extendedKey, includeExtended);
      await p.setString(_variantsKey, jsonEncode(variants));
      await p.setString(_peopleKey, jsonEncode(people));
      await p.setString(_lastPickedKey, jsonEncode(lastPicked));
      await p.setString(_lifeFactsKey, jsonEncode(lifeFacts));
      await p.setBool(_almanacKey, almanacChecks);
    } on Object catch (e) {
      debugPrint('Muhurta activity preferences not saved: $e');
    }
  }

  /// Sets one entry of an activity (null clears it) and recomputes.
  Future<void> setInput(String activity, String field, Object? value) async {
    final m = {...?inputs[activity]};
    if (value == null) {
      m.remove(field);
    } else {
      m[field] = value;
    }
    inputs = {...inputs, activity: m}..removeWhere((_, v) => v.isEmpty);
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  /// Sets one of "your details" (null clears it) and rescans.
  Future<void> setDetail(String field, Object? value) async {
    final m = {...details};
    if (value == null) {
      m.remove(field);
    } else {
      m[field] = value;
    }
    details = m;
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  /// Clears every one of "your details".
  Future<void> clearDetails() async {
    details = {};
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  /// Follows [option] for the variant [group] (null: show every reading)
  /// and rescans.
  Future<void> setVariant(String group, String? option) async {
    final m = {...variants};
    if (option == null) {
      m.remove(group);
    } else {
      m[group] = option;
    }
    variants = m;
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  /// Turns the extended-list texts on or off and rescans.
  Future<void> setIncludeExtended(bool on) async {
    if (on == includeExtended) {
      return;
    }
    includeExtended = on;
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  Map<String, Map<String, Object?>> peopleOf(String activity) =>
      people[activity] ?? const {};

  Object? lifeFact(String activity, String id) => lifeFacts[activity]?[id];

  Future<void> setPerson(
      String activity, String slot, Map<String, Object?>? birth) async {
    final m = {
      for (final e in peopleOf(activity).entries)
        e.key: Map<String, Object?>.of(e.value),
    };
    if (birth == null) {
      m.remove(slot);
    } else {
      m[slot] = birth;
    }
    people = {...people, activity: m}..removeWhere((_, v) => v.isEmpty);
    final id = birth?['id'];
    if (id is String) {
      lastPicked = {...lastPicked, slot: id};
    }
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  Future<void> setLifeFact(String activity, String id, Object? value) async {
    final m = {...?lifeFacts[activity]};
    if (value == null) {
      m.remove(id);
    } else {
      m[id] = value;
    }
    lifeFacts = {...lifeFacts, activity: m}..removeWhere((_, v) => v.isEmpty);
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  Future<void> setAlmanacChecks(bool on) async {
    if (on == almanacChecks) return;
    almanacChecks = on;
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  /// Replaces the rule options and recomputes.
  Future<void> setOptions(RuleOptions o) async {
    options = o;
    notifyListeners();
    await _savePrefs();
    await refresh();
  }

  /// Re-evaluates "now" at the current minute (drops the day's instant).
  Future<void> refreshNow() async {
    _nowInstant = null;
    await refresh(forceNow: true);
  }

  Future<SpecBundle> _bundle() async {
    final cached = _spec;
    if (cached != null) {
      return cached;
    }
    final (texts, manifest) = await loadSpecAssets();
    return _spec = SpecBundle(texts, manifest);
  }

  /// Runs [fn] on the engine isolate, sending the spec when the isolate
  /// has none (first task, or after a restart).
  Future<T> _run<A, T>(
    FutureOr<T> Function(A) fn,
    A Function(SpecBundle?) arg,
  ) async {
    if (!_workerHasSpec) {
      final r = await EngineWorker.run(fn, arg(await _bundle()));
      _workerHasSpec = true;
      _spec = null; // the isolate keeps the decoded data
      return r;
    }
    try {
      return await EngineWorker.run(fn, arg(null));
    } on Object catch (e) {
      if (!'$e'.contains(specNotLoaded)) {
        rethrow;
      }
      _workerHasSpec = false;
      return _run(fn, arg);
    }
  }

  Future<void> _ensureCatalog() async {
    if (catalog != null) {
      return;
    }
    catalog = await _run(ruleCatalog, (s) => s);
  }

  /// Computes (or reads) the verdicts for the current instant.
  Future<void> refresh({bool forceNow = false}) async {
    final k = kernelPath;
    final masa = masaSystem;
    if (k == null || masa == null) {
      return;
    }
    final gen = ++_generation;
    await _loadPrefs();
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _ensureCatalog();
      final now = _minute(_clock());
      final settings = _settingsKey;
      String? diskKey;
      DateTime instant;
      if (moment != null) {
        instant = moment!;
      } else {
        // "Now": one instant per local day, place and settings.
        diskKey = _digest('${_localDate(now)}|$settings');
        final held = _nowInstant;
        if (!forceNow && held != null && _localDate(held) == _localDate(now)) {
          instant = held;
        } else {
          instant = now;
          if (!forceNow) {
            final cached = await _store.readMap(cacheNamespace, diskKey);
            if (cached != null && gen == _generation) {
              final at = DateTime.tryParse('${cached['utc']}');
              if (at != null) {
                _nowInstant = at.toLocal();
                _memo['${cached['utc']}|$settings'] = cached;
                day = cached;
                return;
              }
            }
          }
        }
        _nowInstant = instant;
      }
      final iso = _iso(instant);
      final memoKey = '$iso|$settings';
      var v = _memo[memoKey];
      if (v == null) {
        DayJob job(SpecBundle? s) => DayJob(
              kernel: k,
              spec: s,
              utcIso: iso,
              latitude: latitude,
              longitude: longitude,
              timezone: timezone,
              masaSystem: masa,
              inputs: inputs,
              options: options,
            );
        v = {...await _run(evaluateDay, job), 'utc': iso};
        _memo[memoKey] = v;
        while (_memo.length > 12) {
          _memo.remove(_memo.keys.first);
        }
        if (diskKey != null) {
          unawaited(_store.writeJson(cacheNamespace, diskKey, v));
        }
      }
      if (gen == _generation) {
        day = v;
      }
    } on Object catch (e) {
      if (gen == _generation) {
        error = '$e';
      }
    } finally {
      if (gen == _generation) {
        busy = false;
        notifyListeners();
      }
    }
    if (gen == _generation && day != null) {
      unawaited(_scanUnified(gen));
    }
  }

  bool _workerHasUnified = false;
  final LinkedHashMap<String, Map<String, Object?>> _unifiedMemo =
      LinkedHashMap();

  /// The personal entries the unified classifier reads, per activity.
  Map<String, Map<String, Object?>> get _personalInputs {
    const keep = {
      'pregnancy.month_ordinal',
      'pregnancy.is_first',
      'travel.direction',
      'birth.civil_date',
      'travel.previous_departure_civil_date',
      'travel.return_entry_civil_date',
    };
    final out = <String, Map<String, Object?>>{};
    for (final e in inputs.entries) {
      final m = {
        for (final f in e.value.entries)
          if (keep.contains(f.key)) f.key: f.value,
      };
      if (m.isNotEmpty) {
        out[e.key] = m;
      }
    }
    return out;
  }

  static double _jdOf(DateTime utc) =>
      utc.toUtc().millisecondsSinceEpoch / 86400000.0 + 2440587.5;

  Future<Map<String, Object?>> _runUnified(
      UnifiedJob Function(String? classifier) job, bool background) async {
    if (!_workerHasUnified) {
      final r = await EngineWorker.run(
          scanUnifiedRules, job(await _unifiedAsset()),
          background: background);
      _workerHasUnified = true;
      return r;
    }
    try {
      return await EngineWorker.run(scanUnifiedRules, job(null),
          background: background);
    } on Object catch (e) {
      if (!'$e'.contains(unifiedNotLoaded)) {
        rethrow;
      }
      _workerHasUnified = false;
      return _runUnified(job, background);
    }
  }

  /// Activities in the order a scan visits them: the last opened, the
  /// priority ones, then the rest of the catalog.
  List<String> _scanOrder() {
    final cat = [
      for (final a in (catalog?['activities'] as List?) ?? const [])
        Map<String, Object?>.from(a as Map),
    ];
    final ids = <String>[
      ...recentActivities,
      for (final a in cat)
        if (a['priority'] == true) '${a['id']}',
      for (final a in cat) '${a['id']}',
    ];
    return {...ids}.toList();
  }

  /// How many activities the shown windows cover, and of how many.
  int unifiedDone = 0;

  /// True while the scan looks further ahead than the first days.
  bool unifiedExtending = false;
  int unifiedTotal = 0;

  /// Tests turn slicing off to compare a sliced scan with a whole one.
  @visibleForTesting
  bool sliceScans = true;

  static const _sliceFirst = 6;
  static const _sliceNext = 12;

  /// Runs a scan in slices on the engine isolate and joins them into the
  /// result one call would give (same activities in the same order, same
  /// values). [onPart] gets the join so far after each slice.
  Future<Map<String, Object?>> _runSliced(
    UnifiedJob Function(
            String? classifier, List<String>? only, List<String>? except)
        job, {
    required bool background,
    bool extending = false,
    void Function(Map<String, Object?> part)? onPart,
  }) async {
    final order = _scanOrder();
    final slices = <List<String>>[];
    for (var i = 0; i < order.length;) {
      final n = !sliceScans
          ? order.length
          : slices.isEmpty
              ? _sliceFirst
              : _sliceNext;
      slices.add(order.sublist(i, i + n > order.length ? order.length : i + n));
      i += n;
    }
    final done = <String>[];
    Map<String, Object?>? joined;
    final acts = <String, Object?>{};
    unifiedTotal = order.length;
    unifiedExtending = extending;
    unifiedDone = 0;
    // The last piece takes whatever the catalog order did not name.
    for (var i = 0; i <= slices.length; i++) {
      final last = i == slices.length;
      final r = await _runUnified(
          (c) => last ? job(c, null, List.of(done)) : job(c, slices[i], null),
          background);
      acts.addAll(Map<String, Object?>.from(r['activities']! as Map));
      done.addAll((r['activities']! as Map).keys.map((k) => '$k'));
      joined = {...r};
      unifiedDone = acts.length;
      if (onPart != null && !last) {
        onPart(_joined(joined, acts));
      }
    }
    return _joined(joined!, acts);
  }

  /// [acts] in the scan's own activity order, with the pieces' bookkeeping
  /// removed.
  static Map<String, Object?> _joined(
      Map<String, Object?> last, Map<String, Object?> acts) {
    final order = [for (final o in last['order']! as List) '$o'];
    return {
      ...last,
      'activities': {
        for (final k in order)
          if (acts.containsKey(k)) k: acts[k],
        for (final e in acts.entries)
          if (!order.contains(e.key)) e.key: e.value,
      },
    }..remove('order');
  }

  /// Windows of every activity from the shown instant's local date: a
  /// 7-day pass first, then 31 days; each result is memoized and the full
  /// one kept on disk per date, place, month system and personal entries.
  Future<void> _scanUnified(int gen) async {
    final k = kernelPath;
    final masa = masaSystem;
    final d = day;
    if (k == null || masa == null || d == null) {
      return;
    }
    final civil = '${d['civil_date']}';
    final utc = DateTime.tryParse('${d['utc']}');
    if (utc == null) {
      return;
    }
    final personal = _personalInputs;
    final det = details;
    final ext = includeExtended;
    final vars = variants;
    final base = jsonEncode([
      civil,
      latitude,
      longitude,
      timezone,
      masa,
      personal,
      det,
      ext,
      vars,
    ]);
    final nowJd = _jdOf(utc);
    bool stale() => gen != _generation;
    Map<String, Object?> withNow(Map<String, Object?> r) =>
        {...r, 'utc': d['utc']};

    final fullKey = _digest('$fullDays|$base');
    final hit = _unifiedMemo[fullKey] ??
        await _store.readMap(unifiedNamespace, fullKey);
    if (stale()) {
      return;
    }
    if (hit != null && hit['now_utc'] == d['utc']) {
      unified = withNow(hit);
      unifiedBusy = false;
      unifiedError = null;
      notifyListeners();
      unawaited(precomputeAnswers());
      return;
    }
    UnifiedJob job(int days, String? cls,
            [List<String>? only, List<String>? except]) =>
        UnifiedJob(
          kernel: k,
          classifier: cls,
          startDate: civil,
          days: days,
          nowJd: nowJd,
          latitude: latitude,
          longitude: longitude,
          timezone: timezone,
          masaSystem: masa,
          inputs: personal,
          details: det,
          includeExtended: ext,
          variants: vars,
          activities: only,
          except: except,
        );
    unifiedBusy = true;
    unifiedError = null;
    if (unified?['start_date'] != civil) {
      unified = null;
    }
    notifyListeners();
    try {
      final quickKey = _digest('$quickDays|$base|$nowJd');
      var quick = _unifiedMemo[quickKey];
      if (quick == null) {
        // Slices, likeliest activities first: each one shows as soon as it
        // is in, and a screen the user opens meanwhile goes ahead of the rest.
        quick = await _runSliced(
          (c, only, except) => job(quickDays, c, only, except),
          background: false,
          onPart: (part) {
            if (stale()) {
              return;
            }
            unified = withNow(part);
            notifyListeners();
          },
        );
        _remember(quickKey, quick);
      }
      if (stale()) {
        return;
      }
      if (hit != null) {
        // Same date, place and entries: the windows hold; only the verdict
        // at the new instant comes from the quick pass.
        final full = _withNowOf(hit, quick);
        _remember(fullKey, full);
        unified = withNow(full);
        return;
      }
      unified = withNow(quick);
      notifyListeners();
      final fresh = await _runSliced(
        (c, only, except) => job(fullDays, c, only, except),
        background: true,
        extending: true,
      );
      final full = {...fresh, 'now_utc': d['utc']};
      _remember(fullKey, full);
      unawaited(_store.writeJson(unifiedNamespace, fullKey, full));
      if (stale()) {
        return;
      }
      unified = withNow(full);
      unawaited(precomputeAnswers());
    } on Object catch (e) {
      if (!stale()) {
        unifiedError = '$e';
      }
    } finally {
      if (!stale()) {
        unifiedBusy = false;
        notifyListeners();
      }
    }
  }

  /// [full] with the "now" verdicts (and instant) of [quick].
  static Map<String, Object?> _withNowOf(
      Map<String, Object?> full, Map<String, Object?> quick) {
    final qa = (quick['activities'] as Map?) ?? const {};
    final fa = (full['activities'] as Map?) ?? const {};
    return {
      ...full,
      'now_jd': quick['now_jd'],
      'now_utc': quick['utc'] ?? full['now_utc'],
      'activities': {
        for (final e in fa.entries)
          '${e.key}': {
            ...Map<String, Object?>.from(e.value as Map),
            if (qa[e.key] is Map) 'now': (qa[e.key] as Map)['now'],
          },
      },
    };
  }

  void _remember(String key, Map<String, Object?> v) {
    _unifiedMemo[key] = v;
    while (_unifiedMemo.length > 4) {
      _unifiedMemo.remove(_unifiedMemo.keys.first);
    }
  }

  /// Changes whenever the shown instant, place, settings, entries or
  /// options change (for views that keep derived results).
  String get stateKey => '${day?['utc']}|$_settingsKey';

  /// The instant of the shown result (local), if any.
  DateTime? get shownInstant {
    final u = day?['utc'];
    return u == null ? null : DateTime.tryParse('$u')?.toLocal();
  }

  /// Whether the shown result is the day's held "now" evaluation.
  bool get showingNow => moment == null;

  Map<String, Object?>? pandit;
  String? panditActivity;
  bool panditBusy = false;
  String? panditError;

  /// Answers kept for the session, and on disk across launches.
  static const panditNamespace = 'muhurta_pandit_v1';
  final LinkedHashMap<String, Map<String, Object?>> _panditMemo =
      LinkedHashMap();
  String? _rulesDigestValue;

  /// A held "now" older than this is not reused for an answer.
  static const heldNowLease = Duration(minutes: 60);

  /// The instant an answer is worked out for: the one the screen already
  /// shows (kept for the day) while it is fresh, else this minute.
  DateTime _answerInstant() {
    final m = moment;
    if (m != null) {
      return m;
    }
    final now = _minute(_clock());
    final held = _nowInstant;
    if (held != null && now.difference(held).abs() < heldNowLease) {
      return held;
    }
    return now;
  }

  /// Digest of everything an answer depends on besides the entries: the
  /// bundled rules, the question table and the ephemeris file.
  Future<String> _rulesDigest(String classifier, String buckets) async =>
      _rulesDigestValue ??=
          _digest('${_digest(classifier)}|${_digest(buckets)}|'
              '${kernelPath?.split('/').last}');

  /// Cache key of an answer: activity, place, instant, entries, settings and
  /// rule data. Nothing else changes the answer.
  String panditKey(
          String activity, DateTime instant, int months, String rulesDigest) =>
      _digest(jsonEncode([
        'pandit-2',
        rulesDigest,
        activity,
        _jdOf(instant.toUtc()),
        latitude,
        longitude,
        timezone,
        masaSystem,
        months,
        includeExtended,
        almanacChecks,
        peopleOf(activity),
        lifeFacts[activity] ?? const {},
      ]));

  /// The answer for [activity] from memory, disk or the engine isolate.
  /// [background] queues behind anything the user is waiting for.
  Future<Map<String, Object?>?> _panditAnswer(String activity,
      {required int months, bool background = false}) async {
    final k = kernelPath;
    final masa = masaSystem;
    if (k == null || masa == null) {
      return null;
    }
    final inst = _answerInstant();
    final cls = await _unifiedAsset();
    final buckets = await rootBundle.loadString(bucketsAssetPath, cache: false);
    final key =
        panditKey(activity, inst, months, await _rulesDigest(cls, buckets));
    final held = _panditMemo[key];
    if (held != null) {
      return held;
    }
    final disk = await _store.readMap(panditNamespace, key);
    if (disk != null) {
      return _rememberPandit(key, Map<String, Object?>.from(disk));
    }
    final r = await EngineWorker.run(
      scanPanditji,
      PanditJob(
        kernel: k,
        classifier: cls,
        buckets: buckets,
        activity: activity,
        nowJd: _jdOf(inst.toUtc()),
        latitude: latitude,
        longitude: longitude,
        timezone: timezone,
        masaSystem: masa,
        people: peopleOf(activity),
        genuine: lifeFacts[activity] ?? const {},
        almanacOn: almanacChecks,
        months: months,
        includeExtended: includeExtended,
      ),
      background: background,
    );
    unawaited(_store.writeJson(panditNamespace, key, r));
    return _rememberPandit(key, r);
  }

  Map<String, Object?> _rememberPandit(String key, Map<String, Object?> v) {
    _panditMemo[key] = v;
    while (_panditMemo.length > 24) {
      _panditMemo.remove(_panditMemo.keys.first);
    }
    return v;
  }

  /// Verdict, next three IST windows and Why for one activity, using
  /// the panditji config, Whose-event? people, and the popular almanac layer.
  /// Served from the session or disk cache when the same question was
  /// already answered for the same instant, place, entries and rules.
  Future<Map<String, Object?>?> runPanditScan(String activity,
      {int months = 12}) async {
    if (kernelPath == null || masaSystem == null) {
      return null;
    }
    panditBusy = true;
    panditError = null;
    panditActivity = activity;
    notifyListeners();
    try {
      final r = await _panditAnswer(activity, months: months);
      pandit = r;
      unawaited(_rememberOpened(activity));
      return r;
    } on Object catch (e) {
      panditError = '$e';
      return null;
    } finally {
      panditBusy = false;
      notifyListeners();
    }
  }

  /// Activities opened last, most recent first (kept across launches).
  List<String> recentActivities = [];
  static const _recentKey = 'muhurta_recent_activities_v1';

  Future<void> _rememberOpened(String activity) async {
    recentActivities = [
      activity,
      ...recentActivities.where((a) => a != activity),
    ].take(3).toList();
    try {
      final p = await _prefs();
      await p.setStringList(_recentKey, recentActivities);
    } on Object catch (e) {
      debugPrint('Recent activities not saved: $e');
    }
  }

  /// Activities worked out ahead of time besides the last opened ones.
  static const likelyActivities = [
    'vivah',
    'griha_pravesh_new',
    'griha_pravesh_old',
  ];

  /// Works out the answers of the activities most likely to be opened next
  /// (the last opened, then vivah and griha pravesh) for this place while the
  /// engine is idle, so opening one shows it at once. Each one waits for the
  /// engine to be free and runs behind anything the user is waiting for; an
  /// answer already known costs nothing.
  Future<void> precomputeAnswers({int months = 12}) async {
    final p = await _prefs();
    recentActivities = p.getStringList(_recentKey) ?? recentActivities;
    final gen = _generation;
    final order = {...recentActivities, ...likelyActivities}.take(4);
    for (final a in order) {
      for (var wait = 0; EngineWorker.pending > 0 && wait < 120; wait++) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      if (gen != _generation || kernelPath == null) {
        return;
      }
      try {
        await _panditAnswer(a, months: months, background: true);
      } on Object catch (e) {
        debugPrint('Answer for $a not precomputed: $e');
      }
    }
  }

  /// Verdicts of [activities] on [count] local dates from [start], at the
  /// shown result's local wall time.
  Future<List<Map<String, Object?>>> evaluateDays({
    required DateTime start,
    required int count,
    required List<String> activities,
  }) async {
    final k = kernelPath;
    final masa = masaSystem;
    final b = day?['birth'] as Map?;
    if (k == null || masa == null || b == null) {
      return const [];
    }
    final dates = [
      for (var i = 0; i < count; i++)
        _localDate(DateTime(start.year, start.month, start.day + i)),
    ];
    final key = _digest(
        jsonEncode([dates, b['hour'], b['minute'], activities, _settingsKey]));
    final hit = _rangeMemo[key];
    if (hit != null) {
      return hit;
    }
    final out = await _run(
      evaluateRange,
      (s) => RangeJob(
        kernel: k,
        spec: s,
        dates: dates,
        hour: b['hour']! as int,
        minute: b['minute']! as int,
        latitude: latitude,
        longitude: longitude,
        timezone: timezone,
        masaSystem: masa,
        activities: activities,
        inputs: inputs,
        options: options,
      ),
    );
    _rangeMemo[key] = out;
    while (_rangeMemo.length > 6) {
      _rangeMemo.remove(_rangeMemo.keys.first);
    }
    return out;
  }

  final LinkedHashMap<String, List<Map<String, Object?>>> _rangeMemo =
      LinkedHashMap();

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
