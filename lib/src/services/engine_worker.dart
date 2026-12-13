import 'dart:async';
import 'dart:collection';
import 'dart:isolate';

/// The one background isolate that calls the native ephemeris engine.
///
/// The engine is not thread-safe (`jme_jpl_is_thread_safe()` returns 0)
/// and keeps process-wide state (open kernel, sidereal mode), so heavy
/// native work from every screen runs here one task at a time instead of
/// in parallel isolates. Caches built by one task (yearly rules, eclipse
/// searches, daily snapshots) stay warm for the next.
///
/// Foreground tasks run before queued background ones; a running task is
/// never interrupted.
class EngineWorker {
  EngineWorker._();

  static Future<SendPort>? _port;
  static Isolate? _isolate;
  static final Queue<_Job> _fore = Queue();
  static final Queue<_Job> _back = Queue();
  static bool _busy = false;

  /// Runs `fn(arg)` on the engine isolate and returns its (sendable)
  /// result.
  ///
  /// [fn] must be a top-level or static function (a tear-off carries no
  /// captured state), and [arg] must be sendable data. A closure written
  /// inside a method can capture `this` and other unsendable objects
  /// (controllers, completers) even when it does not use them, so closures
  /// are not accepted here.
  static Future<T> run<A, T>(
    FutureOr<T> Function(A arg) fn,
    A arg, {
    bool background = false,
  }) {
    submitted++;
    final job = _Job(_Task<A, T>(fn, arg));
    (background ? _back : _fore).add(job);
    _pump();
    return job.done.future.then((v) => v as T);
  }

  /// Tasks submitted since start (for tests: a warm cache submits none).
  static int submitted = 0;

  /// Number of tasks waiting or running (for tests and diagnostics).
  static int get pending => _fore.length + _back.length + (_busy ? 1 : 0);

  static void _pump() {
    if (_busy || (_fore.isEmpty && _back.isEmpty)) {
      return;
    }
    final job = _fore.isNotEmpty ? _fore.removeFirst() : _back.removeFirst();
    _busy = true;
    unawaited(_send(job).whenComplete(() {
      _busy = false;
      _pump();
    }));
  }

  static Future<(bool, Object?, String?)> _roundTrip(_Job job) async {
    final port = await (_port ??= _start());
    final reply = ReceivePort();
    port.send((job.task, reply.sendPort));
    final msg = await reply.first;
    reply.close();
    return msg! as (bool, Object?, String?);
  }

  /// True for an engine failure that is not a property of the inputs: a
  /// pure series (ERFA dtdb) reporting a non-finite value for finite
  /// arguments points at corrupted per-thread engine state, not at the date.
  static bool isEngineStateFault(Object? message) {
    final text = '$message';
    return text.contains('non-finite offset');
  }

  /// Replaces the engine isolate with a fresh one (new per-thread memos);
  /// the next task re-opens the kernel.
  static void restart() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _port = null;
  }

  static Future<void> _send(_Job job) async {
    try {
      var (ok, value, trace) = await _roundTrip(job);
      if (!ok && isEngineStateFault(value)) {
        // Same task, same inputs, on a fresh engine isolate: the result is
        // computed in full again, never patched or rounded.
        restart();
        (ok, value, trace) = await _roundTrip(job);
      }
      if (ok) {
        job.done.complete(value);
      } else {
        job.done.completeError(
          RemoteError('$value', trace ?? ''),
          StackTrace.fromString(trace ?? ''),
        );
      }
    } on Object catch (e, st) {
      job.done.completeError(e, st);
    }
  }

  static Future<SendPort> _start() async {
    final ready = ReceivePort();
    _isolate = await Isolate.spawn(_main, ready.sendPort, debugName: 'engine');
    final port = await ready.first;
    ready.close();
    return port! as SendPort;
  }

  static void _main(SendPort out) {
    final inbox = ReceivePort();
    out.send(inbox.sendPort);
    var chain = Future<void>.value();
    inbox.listen((m) {
      final (task, reply) = m! as (_Task<Object?, Object?>, SendPort);
      chain = chain.then((_) async {
        try {
          reply.send((true, await task.call(), null));
        } on Object catch (e, st) {
          reply.send((false, '$e', '$st'));
        }
      });
    });
  }
}

/// A function and its argument, as sent to the engine isolate.
class _Task<A, T> {
  _Task(this.fn, this.arg);
  final FutureOr<T> Function(A arg) fn;
  final A arg;
  FutureOr<T> call() => fn(arg);
}

class _Job {
  _Job(this.task);
  final _Task<Object?, Object?> task;
  final done = Completer<Object?>();
}
