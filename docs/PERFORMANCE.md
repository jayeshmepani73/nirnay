# Performance: where the time goes

Measured on the build box (x86-64 Linux, JPL DE440 kernel, `flutter test`
VM). Phones are slower in absolute terms; the ranking is the same.

How to reproduce:

- Stage timings and native call counts:
  `PERF=1 flutter test test/perf/profile_test.dart`.
  `jme_compat.jmeStats` records calls, time and repeated identical calls
  per native wrapper.
- CPU sampling of today's panchang (plain Dart VM, with native frames):
  `dart --profiler --profile-period=1000 --sample-buffer-duration=120 tool/prof_panchang.dart <kernel.bsp>`.
  `flutter test` runs without the VM service, so the kundli is profiled by
  stage timings and call counts only.
- App-level timings: `PERF=1 flutter test test/perf/app_timings_test.dart`.

## Root cause

**Almost all of the time is spent inside the native ephemeris engine.**

- One `jme_calc_ut` costs about 0.30–0.36 ms: 303 µs tropical and
  358 µs True Citra sidereal for Jupiter, over 2000 calls.
- Dart-side work (maps, JSON, formatting) is about 2–3% of the panchang
  samples.
- The FFI call overhead and the `julday` calls are negligible: 59k calls
  take 10 ms.

So the cost is set by how many positions each feature asks for:

- The marriage analysis steps Jupiter, Saturn and Venus day by day, and
  bisects sign boundaries 40 times each, across every dasha window. That
  adds up to 61k positions.
- Today's panchang resolves a whole year of festival rules and searches a
  whole year of eclipses to answer for one day.

Identical repeated calls exist (riseTrans: 160 of 220; calcUt: 1,770 of
63k), but they are a small share.

The engine reports `jme_jpl_is_thread_safe() == 0`, and it keeps
process-wide state (open kernel, sidereal mode). Running it in parallel
isolates is therefore unsafe; see "Changes" below.

## Ranked: kundli generation (full run, before)

| # | Stage | Time | Native calls | Why |
|---|---|---:|---|---|
| 1 | masterMarriage | 20,310 ms | 61,521 calcUt, 59,296 julday | Day-step transit scans and sign-boundary bisection over the prediction window, for each dasha period. Cost ≈ calls × 0.33 ms. |
| 2 | dashas | 607 ms | 0 | Pure Dart nested dasha trees (Vimsottari, Chara, Yogini …). |
| 3 | yogasAndCharts | 454 ms | 29 calcUt, 5 riseTrans | Yoga catalog evaluation over 16 vargas. |
| 4 | pointsAndKarakas | 433 ms | 1,095 calcUt | Sensitive points and timing scans. |
| 5 | panchangaSections | 354 ms | 288 calcUt, 60 riseTrans | Muhurta, Svara, Prashna and similar. |
| 6 | shadbalaAndLalKitab | 283 ms | 87 calcUt, 69 riseTrans | Sunrise and sunset for Kala bala. |
| 7 | core | 205 ms | 24 calcUt, 45 riseTrans | Planets, houses, sunrise. |
| 8 | jaiminiSatyaNadi | 95 ms | 37 calcUt | |
| 9 | occultSystems | 72 ms | 16 calcUt | |
| 10 | tajikaElements | 63 ms | 68 calcUt | |
| — | all others | < 40 ms each | | |
| | **Total** | **23.0 s** | 63,197 calcUt (20.5 s), 220 riseTrans (0.8 s) | |

## Ranked: today's panchang (before)

Each panchang task used to start a fresh isolate, so every request was a
cold 24 s.

| # | Step | Cold | Same service, 2nd call | Why |
|---|---|---:|---:|---|
| 1 | Eclipses (year search, filtered to the month) | 14.6 s | 10.6 s | `sol_eclipse_when_loc` 24%, `when_glob` 11%, `lun_eclipse_when` 10% of samples. Not cached. |
| 2 | Festivals (year rule resolution) | 11.2 s | 0.2 s | Angle-crossing searches (`calc_ut` 41% of samples) and window builders, cached per year. |
| 3 | Daily snapshot | 0.6 s | 0.03 s | Tithi, nakshatra and yoga windows, sunrise. |
| 4 | Almanac layer | 0.5 s | 0.16 s | |
| 5 | Calendar period windows | 0.35 s | 0 s | |
| | **Total** | **24.0 s** | **10.9 s** | |

## Changes (results unchanged)

1. **One serial engine isolate** (`lib/src/services/engine_worker.dart`).
   - All native work runs there, foreground first: panchang tasks, kundli
     runs, snapshots, electional and matchmaking. Previously these ran in
     separate isolates that could overlap on a non-thread-safe engine with
     a shared sidereal mode.
   - The panchang service lives on for the life of the isolate, so its
     caches (yearly rules, daily snapshots) serve every later task.
2. **Per-session memo** of pure native calls in `jme_compat`.
   - Covers calcUt, houses, riseTrans and ayanamsa, keyed by every input
     including the sidereal mode.
   - True Citra is restored after each session.
3. **Deferred marriage analysis.**
   - `NatalReport.runPrimary()` writes every other section first, in the
     same order as before.
   - `runDeferred()` then computes the marriage analysis (and the app's
     dosha file) as a background task.
   - For a snapshot, the marriage analysis is computed only when opened.
4. **Eclipse searches reused** within a service.
5. **Panchang day lookup** (`anchor`) moved off the UI isolate onto the
   engine isolate.

Parity:

- 156/156 report files are byte-identical to the Python output.
- A second parity test runs the app path: memoized sessions, the deferred
  step, and another task in between. It also matches (157 files with the
  dosha file).

## After

| Measure | Before | After |
|---|---:|---:|
| Kundli: sections on screen | 23.0 s | 1.8 s (marriage follows in the background, 19.8 s) |
| Kundli: full compute | 23.0 s | 21.7 s |
| Stepper move (time-based sections) | ≈ 23 s (full report) | 1.3–1.4 s |
| Today's panchang, first of the session | 24.0 s | 23.4 s (native; unchanged) |
| Today's panchang, later requests | 24.0 s (fresh isolate) | 0.54 s |
| Festivals or vrats after Today | 11 s (fresh isolate) | cache hit |

## Not done, and why

- **Parallel isolates:** not safe on this engine (see above).
- **Fewer positions in the marriage scans:** for example, coarser steps or
  analytic sign ingress. That would change engine logic and could change
  results.
- **Searching only the current month's eclipses:** the result for the day
  would very likely match, but the search would start from a different
  point, so it is not provably byte-identical.
- **Persisting yearly rules and eclipse searches to disk:** this would
  make the first panchang of a day fast after the first launch of the
  year. It needs cache invalidation tied to the engine and rule versions.

## Verification (bf2d0cb)

- Full `flutter test`: 574 passed, 29 skipped, 0 failed.
  The PERF-gated profiling tests are skipped without `PERF=1`.
- Report parity: 156/156 byte-identical; app-path parity 157/157.
- `make format`, `make lint`, `flutter analyze`: clean.
- App harness (`perf_after2`), before → after:
  - engine init: 33 ms
  - today's panchang, cold: 23.5 s → 22.6 s
  - kundli full compute, including background marriage: 23.0 s → 21.9 s
  - live sections: 68 → 36 ms
  - section opens: 14–531 ms

## Cold start and progressive Today (v2.0.0-test4)

`PERF=1 flutter test test/perf/cold_start_test.dart` runs the app's start
sequence on one fresh engine isolate (box, x86-64):

| Step | Time | Since start |
|---|---:|---:|
| engine init (kernel open) | 36 ms | 37 ms |
| **today core: first content** | 2,212 ms | **2,249 ms** |
| today full (festivals, vrats, eclipses) | 16,320 ms | 18,569 ms |
| prefetch: yearly festivals (background) | 51,573 ms | 70,143 ms |
| prefetch: yearly vrats (background) | 1,000 ms | 71,143 ms |
| prefetch: month (background) | 7,297 ms | 78,441 ms |

Before this change the first content appeared only after the full today,
about 19 s on the box (30–50 s on a phone). Now:

- `todayCore` returns everything except the keys that need the yearly
  festival/vrat rules or the eclipse search (`PanchangService.todayDeferredKeys`),
  listed in `pending_sections`; the home screen shows a placeholder for
  them. Every value present equals the full payload
  (`test/today_core_test.dart`).
- The full payload replaces it and goes to the daily disk cache
  (`today_v2`, keyed by date and place); a launch with a cached day shows
  it at once and refreshes in the background.
- Prefetch (month −1/0/+1, then yearly festivals and vrats) runs as
  background jobs on the engine worker: a task from a screen the user opens
  runs before any queued prefetch, and months come before the 51 s
  festival scan so the Month tab never waits for it. Kundli's deferred
  files already run as background jobs; matchmaking runs on demand.
- The extra serial queue inside `PanchangService.computeTask` was removed;
  it held foreground panchang tasks behind prefetch before they reached
  the worker's priority queues.
- On-device timings: `flutter test integration_test/device_test.dart -d <device>`
  prints `DEVICE` lines (kernel extract, init, today core, today full,
  matchmaking, kundli primary and deferred).
