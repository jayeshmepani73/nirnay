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
    final job = _Job(_Task<A, T>(fn, arg));
    (background ? _back : _fore).add(job);
    _pump();
    return job.done.future.then((v) => v as T);
  }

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

  static Future<void> _send(_Job job) async {
    try {
      final port = await (_port ??= _start());
      final reply = ReceivePort();
      port.send((job.task, reply.sendPort));
      final msg = await reply.first;
      reply.close();
      final (ok, value, trace) = msg! as (bool, Object?, String?);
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
    await Isolate.spawn(_main, ready.sendPort, debugName: 'engine');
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
