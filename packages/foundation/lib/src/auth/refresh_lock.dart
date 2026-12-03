import 'dart:async';
import 'dart:io';
import 'dart:math';

/// Serializes session refreshes that share one stored refresh token.
abstract interface class RefreshLock {
  Future<T> run<T>(Future<T> Function() action);
}

/// A [RefreshLock] shared by every isolate that uses the same [path].
///
/// The lock is a file created with an exclusive create, which the operating
/// system makes atomic. Record locks on an open file are not used because they
/// belong to the whole process, so two isolates of one app would never block
/// each other. A lock file older than [staleAfter] is treated as abandoned by
/// an isolate that stopped while holding it. If the lock cannot be taken
/// within [waitLimit], or the lock directory cannot be written, the action
/// runs anyway so a stuck file never blocks sign-in.
final class FileRefreshLock implements RefreshLock {
  FileRefreshLock(
    this.path, {
    this.staleAfter = const Duration(seconds: 20),
    this.waitLimit = const Duration(seconds: 10),
    this.pollInterval = const Duration(milliseconds: 50),
  });

  final String path;
  final Duration staleAfter;
  final Duration waitLimit;
  final Duration pollInterval;

  static final Random _random = Random();
  Future<void> _tail = Future<void>.value();

  @override
  Future<T> run<T>(Future<T> Function() action) async {
    // Callers in this isolate wait for each other here instead of polling
    // the file against themselves.
    final previous = _tail;
    final released = Completer<void>();
    _tail = released.future;
    await previous;
    String? owner;
    try {
      owner = await _acquire();
      return await action();
    } finally {
      if (owner != null) await _release(owner);
      released.complete();
    }
  }

  Future<String?> _acquire() async {
    final file = File(path);
    final owner =
        '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}';
    final deadline = DateTime.now().add(waitLimit);
    var unusableAttempts = 0;
    while (true) {
      try {
        await file.create(recursive: true, exclusive: true);
        await file.writeAsString(owner, flush: true);
        return owner;
      } on FileSystemException {
        if (!await file.exists()) {
          // Nothing holds the lock, yet it could not be created: the
          // directory is unusable. Retry once in case the holder just left.
          if (++unusableAttempts > 1) return null;
          continue;
        }
        unusableAttempts = 0;
        if (DateTime.now().isAfter(deadline)) return null;
        if (await _removeIfStale(file)) continue;
        await Future<void>.delayed(pollInterval);
      }
    }
  }

  Future<bool> _removeIfStale(File file) async {
    try {
      final modified = await file.lastModified();
      if (DateTime.now().difference(modified) < staleAfter) return false;
      await file.delete();
      return true;
    } on FileSystemException {
      // Released between the checks, or the file cannot be read at all; wait
      // one poll interval either way.
      return false;
    }
  }

  Future<void> _release(String owner) async {
    final file = File(path);
    try {
      // Only remove the lock this call took; a stale takeover may own it now.
      if (await file.readAsString() == owner) await file.delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}
